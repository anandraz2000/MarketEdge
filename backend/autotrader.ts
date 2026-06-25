/**
 * NiftyEdge — Auto-Trader Engine (Real Money)
 *
 * ⚠️  REAL MONEY WARNING ⚠️
 * This module places and exits REAL Upstox orders automatically with no
 * manual confirmation. Losses are your responsibility.
 *
 * HOW IT WORKS:
 *  1. POST /api/autotrader/start  — enable the engine
 *  2. Every 5 min (market hours 9:15–3:15 IST) it calls /api/signals/latest
 *  3. If signal changes → BUY CE/PE: places a real order via trading route
 *  4. Monitors open position every 5 min for stop-loss or signal reversal
 *  5. Auto square-off at 3:20 PM IST daily
 *  6. GET /api/autotrader/status — live status + full audit log
 *  7. POST /api/autotrader/stop  — kill switch (also exits open position)
 *
 * REQUIRES: trading.ts routes + OAuth token (POST /api/trading/auth/token)
 */

import { Router, type IRouter } from "express";

const router: IRouter = Router();
const UPSTOX_BASE = "https://api.upstox.com/v2";

// ── Shared token — set by trading.ts after OAuth completes ───────────────────
let LOCAL_TOKEN: string | null = null;

/**
 * Called by trading.ts immediately after OAuth token is saved.
 * If the engine is not running, this automatically triggers a smart-start.
 */
export function setSharedToken(token: string | null): void {
  LOCAL_TOKEN = token;
  if (token && !STATE.running) {
    console.log("[AutoTrader] Token received — auto-starting engine...");
    void _autoSmartStart();
  }
}

function getToken(): string | null { return LOCAL_TOKEN; }

// ── Config ───────────────────────────────────────────────────────────────────
interface AutoTraderConfig {
  max_lots: number;           // max lots per trade (default 3)
  max_daily_loss: number;     // stop auto-trading if day loss > this (₹)
  product: "D" | "I";        // D=intraday MIS, I=NRML overnight
  poll_interval_ms: number;   // check interval (default 5 min)
  stop_loss_pct: number;      // exit if position loss > X% of entry (default 40%)
  instrument_token_ce: string; // NSE_FO|xxx for current week CE strike
  instrument_token_pe: string; // NSE_FO|xxx for current week PE strike
}

// ── State ────────────────────────────────────────────────────────────────────
interface AutoTraderState {
  running: boolean;
  started_at: string | null;
  stopped_at: string | null;
  last_signal: string | null;
  last_poll: string | null;
  current_position: {
    side: "CE" | "PE" | null;
    lots: number;
    entry_price: number;
    entry_time: string;
    order_id: string;
    instrument_token: string;
  } | null;
  today_pnl: number;
  trades_today: number;
  log: Array<{ time: string; level: "INFO" | "WARN" | "ERROR" | "TRADE"; msg: string }>;
}

const CONFIG: AutoTraderConfig = {
  max_lots: 3,
  max_daily_loss: 15000,
  product: "D",
  poll_interval_ms: 5 * 60 * 1000,
  stop_loss_pct: 40,
  instrument_token_ce: "",
  instrument_token_pe: "",
};

const STATE: AutoTraderState = {
  running: false,
  started_at: null,
  stopped_at: null,
  last_signal: null,
  last_poll: null,
  current_position: null,
  today_pnl: 0,
  trades_today: 0,
  log: [],
};

let _timer: ReturnType<typeof setInterval> | null = null;

// ── Helpers ──────────────────────────────────────────────────────────────────
function log(level: AutoTraderState["log"][0]["level"], msg: string) {
  const entry = { time: new Date().toISOString(), level, msg };
  STATE.log.unshift(entry); // newest first
  if (STATE.log.length > 200) STATE.log.pop();
  console.log(`[AutoTrader][${level}] ${msg}`);
}

function nowIST(): Date {
  return new Date(new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" }));
}

function isMarketHours(): boolean {
  const now = nowIST();
  const day = now.getDay(); // 0=Sun, 6=Sat
  if (day === 0 || day === 6) return false;
  const h = now.getHours(), m = now.getMinutes();
  const mins = h * 60 + m;
  return mins >= 9 * 60 + 15 && mins <= 15 * 60 + 15; // 9:15 to 15:15
}

function isSquareOffTime(): boolean {
  const now = nowIST();
  const h = now.getHours(), m = now.getMinutes();
  const mins = h * 60 + m;
  return mins >= 15 * 60 + 20; // 15:20 IST
}

async function upstoxPost(path: string, body: unknown): Promise<Record<string, unknown>> {
  const token = getToken();
  if (!token) throw new Error("No OAuth token — authenticate first via /api/trading/auth");
  const res = await fetch(`${UPSTOX_BASE}${path}`, {
    method: "POST",
    headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json", Accept: "application/json" },
    body: JSON.stringify(body),
  });
  const data = await res.json() as Record<string, unknown>;
  if (!res.ok) throw new Error(`Upstox ${path} ${res.status}: ${JSON.stringify(data)}`);
  return data;
}

async function upstoxGet(path: string, params?: Record<string, string>): Promise<Record<string, unknown>> {
  const token = getToken();
  if (!token) throw new Error("No OAuth token");
  const url = new URL(`${UPSTOX_BASE}${path}`);
  if (params) for (const [k, v] of Object.entries(params)) url.searchParams.set(k, v);
  const res = await fetch(url.toString(), {
    headers: { Authorization: `Bearer ${token}`, Accept: "application/json" },
  });
  const data = await res.json() as Record<string, unknown>;
  if (!res.ok) throw new Error(`Upstox GET ${path} ${res.status}: ${JSON.stringify(data)}`);
  return data;
}

// ── Fetch current NiftyEdge signal from our own API ──────────────────────────
async function fetchSignal(): Promise<string> {
  try {
    const res = await fetch("http://localhost:80/api/signals/latest");
    const d = await res.json() as Record<string, unknown>;
    return ((d as Record<string, unknown>)?.signal as string) ?? "HOLD";
  } catch {
    return "HOLD";
  }
}

// ── Place a new entry order ──────────────────────────────────────────────────
async function enterTrade(side: "CE" | "PE"): Promise<void> {
  if (STATE.current_position) {
    log("WARN", `Already in ${STATE.current_position.side} position — skip entry`);
    return;
  }
  const token = side === "CE" ? CONFIG.instrument_token_ce : CONFIG.instrument_token_pe;
  if (!token) {
    log("ERROR", `instrument_token_${side.toLowerCase()} not configured — cannot enter trade`);
    return;
  }
  const qty = CONFIG.max_lots * 50;
  log("TRADE", `ENTER ${side} — qty ${qty} (${CONFIG.max_lots} lots) @ MARKET`);
  try {
    const data = await upstoxPost("/order/place", {
      quantity: qty, product: CONFIG.product, validity: "DAY", price: 0,
      tag: "niftyedge-auto", instrument_token: token,
      order_type: "MARKET", transaction_type: "BUY",
      disclosed_quantity: 0, trigger_price: 0, is_amo: false,
    });
    const orderId = ((data?.data as Record<string, unknown>)?.order_id as string) ?? "unknown";
    log("TRADE", `Entry order placed. Order ID: ${orderId}`);
    STATE.current_position = {
      side, lots: CONFIG.max_lots,
      entry_price: 0, // filled price comes from order status poll
      entry_time: new Date().toISOString(),
      order_id: orderId,
      instrument_token: token,
    };
    STATE.trades_today++;
  } catch (err) {
    log("ERROR", `Entry failed: ${String(err)}`);
  }
}

// ── Exit open position ────────────────────────────────────────────────────────
async function exitTrade(reason: string): Promise<void> {
  const pos = STATE.current_position;
  if (!pos) return;
  const qty = pos.lots * 50;
  log("TRADE", `EXIT ${pos.side} — ${qty} shares @ MARKET. Reason: ${reason}`);
  try {
    const data = await upstoxPost("/order/place", {
      quantity: qty, product: CONFIG.product, validity: "DAY", price: 0,
      tag: "niftyedge-auto-exit", instrument_token: pos.instrument_token,
      order_type: "MARKET", transaction_type: "SELL",
      disclosed_quantity: 0, trigger_price: 0, is_amo: false,
    });
    const orderId = ((data?.data as Record<string, unknown>)?.order_id as string) ?? "unknown";
    log("TRADE", `Exit order placed. Order ID: ${orderId}`);
    STATE.current_position = null;
  } catch (err) {
    log("ERROR", `Exit failed: ${String(err)}`);
  }
}

// ── Check existing position LTP & stop-loss ───────────────────────────────────
async function checkPositionHealth(): Promise<void> {
  const pos = STATE.current_position;
  if (!pos) return;
  try {
    const d = await upstoxGet("/portfolio/short-term-positions");
    const list = (d?.data as unknown[]) ?? [];
    type RawPos = { instrument_token?: string; pnl?: number; unrealised_pnl?: number; last_price?: number; average_price?: number; quantity?: number };
    const match = (list as RawPos[]).find((p) => p.instrument_token === pos.instrument_token);
    if (!match) {
      log("INFO", "Position not found in live positions (may have squared off)");
      STATE.current_position = null;
      return;
    }
    const pnl = Number(match.pnl ?? match.unrealised_pnl ?? 0);
    const ltp = Number(match.last_price ?? 0);
    const avgPrice = Number(match.average_price ?? 0);
    if (pos.entry_price === 0 && avgPrice > 0) pos.entry_price = avgPrice;
    STATE.today_pnl = pnl;
    log("INFO", `Position health: ${pos.side} LTP=₹${ltp} Avg=₹${avgPrice} P&L=₹${pnl.toFixed(0)}`);

    // Stop-loss check
    if (avgPrice > 0) {
      const lossPct = ((avgPrice - ltp) / avgPrice) * 100;
      if (lossPct >= CONFIG.stop_loss_pct) {
        await exitTrade(`Stop-loss triggered: loss ${lossPct.toFixed(1)}% > ${CONFIG.stop_loss_pct}%`);
        return;
      }
    }
    // Daily max loss check
    if (STATE.today_pnl <= -CONFIG.max_daily_loss) {
      await exitTrade(`Daily max loss hit: ₹${Math.abs(STATE.today_pnl).toFixed(0)}`);
      log("WARN", "Auto-trader stopping due to max daily loss breach");
      stopAutoTrader();
    }
  } catch (err) {
    log("ERROR", `Position health check failed: ${String(err)}`);
  }
}

// ── Main polling loop ─────────────────────────────────────────────────────────
async function poll(): Promise<void> {
  if (!STATE.running) return;
  STATE.last_poll = new Date().toISOString();

  // Check auth
  if (!getToken()) {
    log("ERROR", "No OAuth token — auto-trader paused. Authenticate via /api/trading/auth");
    return;
  }

  // Square-off time: exit any open position and stop
  if (isSquareOffTime()) {
    if (STATE.current_position) {
      await exitTrade("Auto square-off at 3:20 PM IST");
    }
    log("INFO", "Market close time reached — auto-trader stopping for the day");
    stopAutoTrader();
    return;
  }

  if (!isMarketHours()) {
    log("INFO", "Outside market hours (9:15–3:15 IST) — skipping poll");
    return;
  }

  // Check existing position health (stop-loss, daily loss)
  if (STATE.current_position) {
    await checkPositionHealth();
    if (!STATE.current_position) return; // was exited
  }

  // Fetch fresh signal
  const signal = await fetchSignal();
  log("INFO", `Signal: ${signal} | Position: ${STATE.current_position?.side ?? "NONE"}`);
  STATE.last_signal = signal;

  const pos = STATE.current_position;

  // No position — check if we should enter
  if (!pos) {
    if (signal === "BUY CE") await enterTrade("CE");
    else if (signal === "BUY PE") await enterTrade("PE");
    else log("INFO", "Signal is HOLD — no entry");
    return;
  }

  // Existing position — check for signal reversal
  if (pos.side === "CE" && signal === "BUY PE") {
    await exitTrade("Signal reversed to BUY PE");
    await enterTrade("PE");
  } else if (pos.side === "PE" && signal === "BUY CE") {
    await exitTrade("Signal reversed to BUY CE");
    await enterTrade("CE");
  } else if (signal === "HOLD") {
    // Optional: exit on HOLD (conservative mode — disabled by default)
    // await exitTrade("Signal turned HOLD");
    log("INFO", "Signal is HOLD — holding existing position");
  }
}


// ── Internal auto-start triggered when OAuth token becomes available ──────────
async function _autoSmartStart(): Promise<void> {
  if (STATE.running) return;
  let niftyLtp = 24000;
  try {
    const d = await upstoxGet("/market-quote/ltp", { instrument_key: "NSE_INDEX|Nifty 50" });
    niftyLtp = Number(((d?.data as Record<string,unknown>)?.["NSE_INDEX_Nifty 50"] as {last_price?:number})?.last_price ?? 24000);
  } catch { /* use fallback */ }
  if (niftyLtp < 10000) niftyLtp = 24000;

  const atm   = Math.round(niftyLtp / 50) * 50;
  const ceSt  = atm + 100;
  const peSt  = atm - 100;

  const now = new Date(new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" }));
  const daysToThurs = (4 - now.getDay() + 7) % 7 || 7;
  const exp = new Date(now);
  exp.setDate(now.getDate() + daysToThurs);
  const expiry = exp.toISOString().slice(0, 10);

  let ceToken = ""; let peToken = "";
  try {
    const chain = await upstoxGet("/option/chain", { instrument_key: "NSE_INDEX|Nifty 50", expiry_date: expiry });
    type Row = { call_options?: { instrument_key?: string; strike_price?: number }; put_options?: { instrument_key?: string; strike_price?: number } };
    for (const row of ((chain?.data as Row[]) ?? [])) {
      if (row.call_options && Math.round(Number(row.call_options.strike_price ?? 0)) === ceSt) ceToken = row.call_options.instrument_key ?? "";
      if (row.put_options  && Math.round(Number(row.put_options.strike_price  ?? 0)) === peSt) peToken = row.put_options.instrument_key  ?? "";
      if (ceToken && peToken) break;
    }
  } catch (err) { console.error("[AutoTrader] Chain fetch failed in auto-start:", err); return; }

  if (!ceToken || !peToken) { console.error(`[AutoTrader] Could not resolve CE/PE tokens for ${ceSt}/${peSt} on ${expiry}`); return; }

  CONFIG.instrument_token_ce = ceToken;
  CONFIG.instrument_token_pe = peToken;
  startAutoTrader();
  log("INFO", `Auto-started: Nifty=${niftyLtp} ATM=${atm} CE=${ceSt}(${ceToken}) PE=${peSt}(${peToken}) Expiry=${expiry}`);
}

// ── Start / Stop ──────────────────────────────────────────────────────────────
function startAutoTrader() {
  if (STATE.running) return;
  STATE.running = true;
  STATE.started_at = new Date().toISOString();
  STATE.stopped_at = null;
  STATE.log = [];
  STATE.today_pnl = 0;
  STATE.trades_today = 0;
  log("INFO", `Auto-trader STARTED. Config: ${CONFIG.max_lots} lots, max loss ₹${CONFIG.max_daily_loss}, SL ${CONFIG.stop_loss_pct}%, poll ${CONFIG.poll_interval_ms / 60000}min`);
  // Immediate first poll
  void poll();
  _timer = setInterval(() => { void poll(); }, CONFIG.poll_interval_ms);
}

function stopAutoTrader() {
  if (_timer) { clearInterval(_timer); _timer = null; }
  STATE.running = false;
  STATE.stopped_at = new Date().toISOString();
  log("INFO", "Auto-trader STOPPED");
}

// ─────────────────────────────────────────────────────────────────────────────
// HTTP ROUTES
// ─────────────────────────────────────────────────────────────────────────────

// GET /api/autotrader/status
router.get("/autotrader/status", (_req, res): void => {
  res.json({
    running: STATE.running,
    started_at: STATE.started_at,
    stopped_at: STATE.stopped_at,
    last_signal: STATE.last_signal,
    last_poll: STATE.last_poll,
    current_position: STATE.current_position,
    today_pnl: STATE.today_pnl,
    trades_today: STATE.trades_today,
    market_hours: isMarketHours(),
    square_off_time: isSquareOffTime(),
    config: CONFIG,
    log: STATE.log.slice(0, 50),
  });
});

// POST /api/autotrader/start
// Body: { max_lots, max_daily_loss, stop_loss_pct, instrument_token_ce, instrument_token_pe, product }
router.post("/autotrader/start", (req, res): void => {
  if (STATE.running) {
    res.json({ ok: false, message: "Already running. Stop first to reconfigure." });
    return;
  }
  const b = req.body as Partial<AutoTraderConfig>;
  if (b.max_lots) CONFIG.max_lots = Number(b.max_lots);
  if (b.max_daily_loss) CONFIG.max_daily_loss = Number(b.max_daily_loss);
  if (b.stop_loss_pct) CONFIG.stop_loss_pct = Number(b.stop_loss_pct);
  if (b.poll_interval_ms) CONFIG.poll_interval_ms = Number(b.poll_interval_ms);
  if (b.instrument_token_ce) CONFIG.instrument_token_ce = String(b.instrument_token_ce);
  if (b.instrument_token_pe) CONFIG.instrument_token_pe = String(b.instrument_token_pe);
  if (b.product) CONFIG.product = b.product;

  if (!CONFIG.instrument_token_ce || !CONFIG.instrument_token_pe) {
    res.status(400).json({
      ok: false,
      error: "instrument_token_ce and instrument_token_pe are required",
      hint: "Get them from GET /api/trading/option-chain?expiry=YYYY-MM-DD and copy the instrument_key values for your CE and PE strikes",
    });
    return;
  }
  if (!getToken()) {
    res.status(401).json({
      ok: false,
      error: "No OAuth token. Authenticate first via GET /api/trading/auth/url",
    });
    return;
  }
  startAutoTrader();
  res.json({ ok: true, message: "Auto-trader started", config: CONFIG });
});

// POST /api/autotrader/stop  — EMERGENCY KILL SWITCH
router.post("/autotrader/stop", async (req, res): Promise<void> => {
  const exitPos = (req.body as { exit_position?: boolean }).exit_position !== false;
  if (STATE.current_position && exitPos) {
    await exitTrade("Manual stop — kill switch");
  }
  stopAutoTrader();
  res.json({ ok: true, message: "Auto-trader stopped", position_exited: exitPos && STATE.current_position === null });
});

// PATCH /api/autotrader/config — update config while running
router.patch("/autotrader/config", (req, res): void => {
  const b = req.body as Partial<AutoTraderConfig>;
  if (b.max_lots) CONFIG.max_lots = Number(b.max_lots);
  if (b.max_daily_loss) CONFIG.max_daily_loss = Number(b.max_daily_loss);
  if (b.stop_loss_pct) CONFIG.stop_loss_pct = Number(b.stop_loss_pct);
  if (b.instrument_token_ce) CONFIG.instrument_token_ce = String(b.instrument_token_ce);
  if (b.instrument_token_pe) CONFIG.instrument_token_pe = String(b.instrument_token_pe);
  if (b.product) CONFIG.product = b.product;
  log("INFO", `Config updated: lots=${CONFIG.max_lots}, maxLoss=₹${CONFIG.max_daily_loss}, SL=${CONFIG.stop_loss_pct}%`);
  res.json({ ok: true, config: CONFIG });
});

// POST /api/autotrader/force-poll — trigger a poll immediately (for testing)
router.post("/autotrader/force-poll", async (_req, res): Promise<void> => {
  await poll();
  res.json({ ok: true, last_poll: STATE.last_poll, signal: STATE.last_signal, log: STATE.log.slice(0, 10) });
});

// POST /api/autotrader/exit-position — manually exit open position
router.post("/autotrader/exit-position", async (_req, res): Promise<void> => {
  if (!STATE.current_position) {
    res.json({ ok: false, message: "No open position" });
    return;
  }
  await exitTrade("Manual exit via API");
  res.json({ ok: true, message: "Exit order placed", position_cleared: STATE.current_position === null });
});

// GET /api/autotrader/log — full audit log
router.get("/autotrader/log", (_req, res): void => {
  res.json({ log: STATE.log, total: STATE.log.length });
});


// ─────────────────────────────────────────────────────────────────────────────
// SMART AUTO-CONFIG
// GET /api/autotrader/auto-config
// The app calls this once. It automatically:
//   1. Fetches current Nifty 50 LTP (authenticated live, or falls back to signal API)
//   2. Computes ATM = round(ltp / 50) * 50
//   3. CE strike = ATM + 100, PE strike = ATM - 100
//   4. Detects nearest-Thursday expiry
//   5. Loads the full option chain for that expiry
//   6. Finds the exact instrument tokens for CE and PE strikes
//   7. Returns them so the app can one-tap start
// ─────────────────────────────────────────────────────────────────────────────
router.get("/autotrader/auto-config", async (req, res): Promise<void> => {
  try {
    // ── Step 1: Get live Nifty LTP ────────────────────────────────────────────
    let niftyLtp: number;
    try {
      if (getToken()) {
        const ltpData = await upstoxGet("/market-quote/ltp", { instrument_key: "NSE_INDEX|Nifty 50" });
        const key = "NSE_INDEX_Nifty 50";
        niftyLtp = Number(
          ((ltpData?.data as Record<string, unknown>)?.[key] as { last_price?: number })?.last_price ?? 0
        );
      } else {
        niftyLtp = 0;
      }
    } catch {
      niftyLtp = 0;
    }

    // Fallback: hit our own signals API (unauthenticated, uses last candle close)
    if (!niftyLtp || niftyLtp < 10000) {
      try {
        const sigRes = await fetch("http://localhost:80/api/signals/latest");
        const sigData = await sigRes.json() as Record<string, unknown>;
        niftyLtp = Number(sigData?.nifty_ltp ?? sigData?.spot ?? 0);
      } catch { niftyLtp = 24000; }
    }
    if (!niftyLtp || niftyLtp < 10000) niftyLtp = 24000;

    // ── Step 2: Calculate ATM and strikes ─────────────────────────────────────
    const atmStrike = Math.round(niftyLtp / 50) * 50;
    const ceStrike  = atmStrike + 100;
    const peStrike  = atmStrike - 100;

    // ── Step 3: Find nearest Thursday expiry ──────────────────────────────────
    const now = new Date(new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" }));
    const dayOfWeek = now.getDay(); // 0=Sun … 6=Sat
    const daysToThurs = (4 - dayOfWeek + 7) % 7 || 7;
    const expiryDate = new Date(now);
    expiryDate.setDate(now.getDate() + daysToThurs);
    const expiry = expiryDate.toISOString().slice(0, 10);

    // ── Step 4: Load option chain ─────────────────────────────────────────────
    if (!getToken()) {
      // No token — return computed config without instrument tokens
      res.json({
        ok: true, nifty_ltp: niftyLtp, atm_strike: atmStrike,
        ce_strike: ceStrike, pe_strike: peStrike, expiry,
        instrument_token_ce: "", instrument_token_pe: "",
        warning: "Not authenticated — instrument tokens not resolved. Complete OAuth first.",
        auth_required: true,
      });
      return;
    }

    let chainData: Record<string, unknown>;
    try {
      chainData = await upstoxGet("/option/chain", {
        instrument_key: "NSE_INDEX|Nifty 50",
        expiry_date: expiry,
      });
    } catch (err) {
      res.status(500).json({ error: `Option chain fetch failed: ${String(err)}` });
      return;
    }

    // ── Step 5: Find matching instrument tokens ───────────────────────────────
    type ChainRow = {
      call_options?: { instrument_key?: string; tradingsymbol?: string; strike_price?: number; market_data?: { ltp?: number } };
      put_options?:  { instrument_key?: string; tradingsymbol?: string; strike_price?: number; market_data?: { ltp?: number } };
    };
    const rows = ((chainData?.data as ChainRow[]) ?? []);

    let ceToken = ""; let ceSymbol = ""; let ceLtp = 0;
    let peToken = ""; let peSymbol = ""; let peLtp = 0;

    for (const row of rows) {
      const ce = row.call_options;
      const pe = row.put_options;
      if (ce && Math.round(Number(ce.strike_price ?? 0)) === ceStrike) {
        ceToken  = ce.instrument_key ?? "";
        ceSymbol = ce.tradingsymbol ?? "";
        ceLtp    = Number(ce.market_data?.ltp ?? 0);
      }
      if (pe && Math.round(Number(pe.strike_price ?? 0)) === peStrike) {
        peToken  = pe.instrument_key ?? "";
        peSymbol = pe.tradingsymbol ?? "";
        peLtp    = Number(pe.market_data?.ltp ?? 0);
      }
      if (ceToken && peToken) break;
    }

    req.log.info({ niftyLtp, atmStrike, ceStrike, peStrike, ceToken, peToken, expiry }, "Auto-config resolved");

    res.json({
      ok: true,
      nifty_ltp: niftyLtp,
      atm_strike: atmStrike,
      ce_strike:  ceStrike,
      pe_strike:  peStrike,
      expiry,
      instrument_token_ce: ceToken,
      instrument_token_pe: peToken,
      ce_symbol:  ceSymbol,
      pe_symbol:  peSymbol,
      ce_ltp:     ceLtp,
      pe_ltp:     peLtp,
      auth_required: false,
    });
  } catch (err) {
    req.log.error({ err }, "auto-config failed");
    res.status(500).json({ error: String(err) });
  }
});

// POST /api/autotrader/smart-start
// One-call: auto-config + start. User only provides lots and max_daily_loss.
router.post("/autotrader/smart-start", async (req, res): Promise<void> => {
  if (STATE.running) {
    res.json({ ok: false, message: "Already running." });
    return;
  }
  if (!getToken()) {
    res.status(401).json({ ok: false, error: "Authenticate first via GET /api/trading/auth/url" });
    return;
  }

  const {
    max_lots       = 3,
    max_daily_loss = 15000,
    stop_loss_pct  = 40,
    product        = "D",
  } = req.body as {
    max_lots?: number; max_daily_loss?: number;
    stop_loss_pct?: number; product?: string;
  };

  // Run auto-config inline
  let niftyLtp = 24000;
  try {
    const ltpData = await upstoxGet("/market-quote/ltp", { instrument_key: "NSE_INDEX|Nifty 50" });
    niftyLtp = Number(
      ((ltpData?.data as Record<string, unknown>)?.["NSE_INDEX_Nifty 50"] as { last_price?: number })?.last_price ?? 24000
    );
  } catch { /* use fallback */ }
  if (niftyLtp < 10000) niftyLtp = 24000;

  const atmStrike = Math.round(niftyLtp / 50) * 50;
  const ceStrike  = atmStrike + 100;
  const peStrike  = atmStrike - 100;

  const now = new Date(new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" }));
  const daysToThurs = (4 - now.getDay() + 7) % 7 || 7;
  const expiryDate = new Date(now);
  expiryDate.setDate(now.getDate() + daysToThurs);
  const expiry = expiryDate.toISOString().slice(0, 10);

  let ceToken = ""; let peToken = ""; let ceSymbol = ""; let peSymbol = "";
  try {
    const chainData = await upstoxGet("/option/chain", {
      instrument_key: "NSE_INDEX|Nifty 50", expiry_date: expiry,
    });
    type ChainRow = {
      call_options?: { instrument_key?: string; tradingsymbol?: string; strike_price?: number };
      put_options?:  { instrument_key?: string; tradingsymbol?: string; strike_price?: number };
    };
    for (const row of ((chainData?.data as ChainRow[]) ?? [])) {
      const ce = row.call_options;
      const pe = row.put_options;
      if (ce && Math.round(Number(ce.strike_price ?? 0)) === ceStrike) { ceToken = ce.instrument_key ?? ""; ceSymbol = ce.tradingsymbol ?? ""; }
      if (pe && Math.round(Number(pe.strike_price ?? 0)) === peStrike) { peToken = pe.instrument_key ?? ""; peSymbol = pe.tradingsymbol ?? ""; }
      if (ceToken && peToken) break;
    }
  } catch (err) {
    res.status(500).json({ ok: false, error: `Option chain failed: ${String(err)}` });
    return;
  }

  if (!ceToken || !peToken) {
    res.status(400).json({
      ok: false,
      error: `Could not resolve tokens for CE ${ceStrike} / PE ${peStrike} on ${expiry}`,
      nifty_ltp: niftyLtp, atm: atmStrike, ce_strike: ceStrike, pe_strike: peStrike, expiry,
    });
    return;
  }

  // Apply config and start
  CONFIG.max_lots          = Number(max_lots);
  CONFIG.max_daily_loss    = Number(max_daily_loss);
  CONFIG.stop_loss_pct     = Number(stop_loss_pct);
  CONFIG.product           = product as "D" | "I";
  CONFIG.instrument_token_ce = ceToken;
  CONFIG.instrument_token_pe = peToken;

  startAutoTrader();

  req.log.info({ niftyLtp, atmStrike, ceStrike, peStrike, ceToken, peToken }, "Smart-start complete");
  res.json({
    ok: true,
    message: "Auto-trader started with smart-selected strikes",
    nifty_ltp: niftyLtp,
    atm_strike: atmStrike,
    ce_strike: ceStrike, ce_symbol: ceSymbol, instrument_token_ce: ceToken,
    pe_strike: peStrike, pe_symbol: peSymbol, instrument_token_pe: peToken,
    expiry, config: CONFIG,
  });
});


export default router;
