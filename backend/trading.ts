/**
 * NiftyEdge — Real-Money Trading Routes (Upstox API v2)
 *
 * ⚠️  RISK WARNING ⚠️
 * These routes place REAL orders with REAL money on Upstox.
 * Losses are your responsibility. Test on paper first.
 *
 * SETUP (see SETUP_REAL_TRADING.md):
 *  1. Set UPSTOX_API_KEY    = your App Key (Client ID) in Replit Secrets
 *  2. Set UPSTOX_API_SECRET = your API Secret in Replit Secrets
 *  3. Set UPSTOX_REDIRECT_URI = your redirect URI (e.g. https://your.repl.co/api/trading/auth/callback)
 *  4. GET /api/trading/auth/url  → open in browser → login → paste code
 *  5. POST /api/trading/auth/token  { "code": "..." } → saves access token in memory
 *  6. All trading endpoints use the saved access token automatically
 *
 * Access token is valid for one trading day. Refresh each morning.
 */

import { Router, type IRouter } from "express";
// Auto-start the engine when OAuth token arrives
import { setSharedToken } from "./autotrader";

const router: IRouter = Router();

const UPSTOX_BASE = "https://api.upstox.com/v2";
const APP_KEY    = process.env.UPSTOX_API_KEY    ?? "";
const APP_SECRET = process.env.UPSTOX_API_SECRET ?? "";
const REDIRECT_URI = process.env.UPSTOX_REDIRECT_URI ?? "https://your.repl.co/api/trading/auth/callback";

// ── In-memory token store (resets on server restart — by design) ─────────────
let ACCESS_TOKEN: string | null = null;
let tokenSavedAt: number | null = null;

function tokenAge(): string {
  if (!tokenSavedAt) return "never";
  const mins = Math.floor((Date.now() - tokenSavedAt) / 60000);
  return mins < 60 ? `${mins}m ago` : `${Math.floor(mins / 60)}h ago`;
}

// ── Authenticated Upstox HTTP helpers ─────────────────────────────────────────

async function upstoxGet(path: string, params?: Record<string, string>): Promise<unknown> {
  if (!ACCESS_TOKEN) throw new Error("No Upstox access token. Call GET /api/trading/auth/url first.");
  const url = new URL(`${UPSTOX_BASE}${path}`);
  if (params) for (const [k, v] of Object.entries(params)) url.searchParams.set(k, v);
  const res = await fetch(url.toString(), {
    headers: { Authorization: `Bearer ${ACCESS_TOKEN}`, Accept: "application/json" },
  });
  const body = await res.json() as Record<string, unknown>;
  if (!res.ok) throw new Error(`Upstox ${path} → ${res.status}: ${JSON.stringify(body)}`);
  return body;
}

async function upstoxPost(path: string, body: unknown): Promise<unknown> {
  if (!ACCESS_TOKEN) throw new Error("No Upstox access token.");
  const res = await fetch(`${UPSTOX_BASE}${path}`, {
    method: "POST",
    headers: { Authorization: `Bearer ${ACCESS_TOKEN}`, "Content-Type": "application/json", Accept: "application/json" },
    body: JSON.stringify(body),
  });
  const data = await res.json() as Record<string, unknown>;
  if (!res.ok) throw new Error(`Upstox ${path} → ${res.status}: ${JSON.stringify(data)}`);
  return data;
}

async function upstoxDelete(path: string, params?: Record<string, string>): Promise<unknown> {
  if (!ACCESS_TOKEN) throw new Error("No Upstox access token.");
  const url = new URL(`${UPSTOX_BASE}${path}`);
  if (params) for (const [k, v] of Object.entries(params)) url.searchParams.set(k, v);
  const res = await fetch(url.toString(), {
    method: "DELETE",
    headers: { Authorization: `Bearer ${ACCESS_TOKEN}`, Accept: "application/json" },
  });
  const data = await res.json() as Record<string, unknown>;
  if (!res.ok) throw new Error(`Upstox DELETE ${path} → ${res.status}: ${JSON.stringify(data)}`);
  return data;
}

// ─────────────────────────────────────────────────────────────────────────────
// AUTHENTICATION ROUTES
// ─────────────────────────────────────────────────────────────────────────────

// GET /api/trading/auth/url
// Returns the Upstox OAuth login URL — open this in your browser
router.get("/trading/auth/url", (req, res): void => {
  if (!APP_KEY) {
    res.status(500).json({ error: "UPSTOX_API_KEY not set in environment." });
    return;
  }
  const authUrl = `https://api.upstox.com/v2/login/authorization/dialog?response_type=code&client_id=${encodeURIComponent(APP_KEY)}&redirect_uri=${encodeURIComponent(REDIRECT_URI)}`;
  res.json({
    auth_url: authUrl,
    instructions: "Open auth_url in your browser. Login with your Upstox account. After login, copy the 'code' from the redirect URL and call POST /api/trading/auth/token with { \"code\": \"...\" }",
    redirect_uri: REDIRECT_URI,
    token_status: ACCESS_TOKEN ? `Token present (saved ${tokenAge()})` : "No token — auth required",
  });
});

// GET /api/trading/auth/callback
// Handles the redirect from Upstox OAuth — auto-exchanges code for token
router.get("/trading/auth/callback", async (req, res): Promise<void> => {
  const code = req.query.code as string;
  if (!code) { res.status(400).json({ error: "No code in query params" }); return; }
  try {
    const tokenRes = await fetch("https://api.upstox.com/v2/login/authorization/token", {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded", Accept: "application/json" },
      body: new URLSearchParams({ code, client_id: APP_KEY, client_secret: APP_SECRET, redirect_uri: REDIRECT_URI, grant_type: "authorization_code" }),
    });
    const data = await tokenRes.json() as Record<string, unknown>;
    if (!tokenRes.ok) throw new Error(JSON.stringify(data));
    ACCESS_TOKEN = data.access_token as string;
    tokenSavedAt = Date.now();
    setSharedToken(ACCESS_TOKEN);
    req.log.info("Upstox OAuth token obtained via callback — auto-trader will start");
    // Redirect to app with success message
    res.send(`<html><body style="background:#0D1117;color:#00FF88;font-family:monospace;padding:40px;">
      <h2>✅ NiftyEdge — OAuth Success</h2>
      <p>Access token saved. You can close this tab.</p>
      <p style="color:#8B949E">Token will expire at end of trading day. Re-authenticate tomorrow morning.</p>
    </body></html>`);
  } catch (err) {
    req.log.error({ err }, "OAuth callback failed");
    res.status(500).json({ error: String(err) });
  }
});

// POST /api/trading/auth/token  { "code": "..." }
// Manually exchange auth code for access token
router.post("/trading/auth/token", async (req, res): Promise<void> => {
  const { code } = req.body as { code?: string };
  if (!code) { res.status(400).json({ error: "Provide { code: '...' } in request body" }); return; }
  try {
    const tokenRes = await fetch("https://api.upstox.com/v2/login/authorization/token", {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded", Accept: "application/json" },
      body: new URLSearchParams({ code, client_id: APP_KEY, client_secret: APP_SECRET, redirect_uri: REDIRECT_URI, grant_type: "authorization_code" }),
    });
    const data = await tokenRes.json() as Record<string, unknown>;
    if (!tokenRes.ok) throw new Error(JSON.stringify(data));
    ACCESS_TOKEN = data.access_token as string;
    tokenSavedAt = Date.now();
    setSharedToken(ACCESS_TOKEN);
    req.log.info("Upstox OAuth token obtained via manual exchange — auto-trader will start");
    res.json({ ok: true, message: "Access token saved. Valid until market close today.", token_type: data.token_type, expires_in: data.expires_in });
  } catch (err) {
    req.log.error({ err }, "Token exchange failed");
    res.status(500).json({ error: String(err) });
  }
});

// DELETE /api/trading/auth/logout — clear stored token
router.delete("/trading/auth/logout", (req, res): void => {
  ACCESS_TOKEN = null;
  tokenSavedAt = null;
  setSharedToken(null);
  req.log.info("Upstox token cleared");
  res.json({ ok: true, message: "Token cleared." });
});

// GET /api/trading/auth/status — check if authenticated
router.get("/trading/auth/status", (req, res): void => {
  res.json({
    authenticated: !!ACCESS_TOKEN,
    token_age: tokenAge(),
    app_key_set: !!APP_KEY,
    app_secret_set: !!APP_SECRET,
    redirect_uri: REDIRECT_URI,
  });
});

// ─────────────────────────────────────────────────────────────────────────────
// USER PROFILE & FUNDS
// ─────────────────────────────────────────────────────────────────────────────

// GET /api/trading/profile
router.get("/trading/profile", async (req, res): Promise<void> => {
  try {
    const data = await upstoxGet("/user/profile");
    res.json(data);
  } catch (err) {
    req.log.error({ err }, "Profile fetch failed");
    res.status(500).json({ error: String(err) });
  }
});

// GET /api/trading/funds
// Returns available margin, used margin, total funds
router.get("/trading/funds", async (req, res): Promise<void> => {
  try {
    const data = await upstoxGet("/user/fund-and-margin", { segment: "SEC" });
    res.json(data);
  } catch (err) {
    req.log.error({ err }, "Funds fetch failed");
    res.status(500).json({ error: String(err) });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// MARKET DATA (with auth — gives real-time data)
// ─────────────────────────────────────────────────────────────────────────────

// GET /api/trading/ltp?instrument_key=NSE_FO|...
// Live last traded price for any instrument
router.get("/trading/ltp", async (req, res): Promise<void> => {
  const instrument_key = req.query.instrument_key as string;
  if (!instrument_key) { res.status(400).json({ error: "Provide ?instrument_key=NSE_FO|NIFTY..." }); return; }
  try {
    const data = await upstoxGet("/market-quote/ltp", { instrument_key });
    res.json(data);
  } catch (err) {
    req.log.error({ err }, "LTP fetch failed");
    res.status(500).json({ error: String(err) });
  }
});

// GET /api/trading/option-chain?strike=24000&expiry=2025-01-30&type=CE
// Returns instrument key + current premium for a Nifty option
router.get("/trading/option-chain", async (req, res): Promise<void> => {
  const { expiry } = req.query as Record<string, string>;
  if (!expiry) { res.status(400).json({ error: "Provide ?expiry=YYYY-MM-DD" }); return; }
  try {
    const data = await upstoxGet("/option/chain", {
      instrument_key: "NSE_INDEX|Nifty 50",
      expiry_date: expiry,
    });
    res.json(data);
  } catch (err) {
    req.log.error({ err }, "Option chain failed");
    res.status(500).json({ error: String(err) });
  }
});

// GET /api/trading/nifty-ltp — authenticated live Nifty 50 price
router.get("/trading/nifty-ltp", async (req, res): Promise<void> => {
  try {
    const data = await upstoxGet("/market-quote/ltp", { instrument_key: "NSE_INDEX|Nifty 50" });
    const ltp = ((data as Record<string, unknown>)?.data as Record<string, unknown>)?.["NSE_INDEX_Nifty 50"] as { last_price?: number };
    res.json({ nifty_ltp: ltp?.last_price ?? null, data_source: "Upstox Live (Authenticated)", timestamp: new Date().toISOString() });
  } catch (err) {
    req.log.error({ err }, "Nifty LTP failed");
    res.status(500).json({ error: String(err) });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// ORDER MANAGEMENT
// ─────────────────────────────────────────────────────────────────────────────

// POST /api/trading/order/place
// ⚠️  PLACES A REAL ORDER — USES REAL MONEY
// Body: { instrument_token, transaction_type, quantity, order_type, price?, product?, tag? }
router.post("/trading/order/place", async (req, res): Promise<void> => {
  const {
    instrument_token,
    transaction_type,   // "BUY" | "SELL"
    quantity,           // number of shares (e.g. 50 for 1 lot)
    order_type = "MARKET", // "MARKET" | "LIMIT"
    price = 0,          // limit price (0 for market orders)
    product = "D",      // "D" = intraday/MIS, "I" = NRML (overnight)
    trigger_price = 0,
    tag = "niftyedge",
  } = req.body as {
    instrument_token: string;
    transaction_type: string;
    quantity: number;
    order_type?: string;
    price?: number;
    product?: string;
    trigger_price?: number;
    tag?: string;
  };

  if (!instrument_token || !transaction_type || !quantity) {
    res.status(400).json({
      error: "Required: instrument_token, transaction_type (BUY/SELL), quantity",
      example: { instrument_token: "NSE_FO|...", transaction_type: "BUY", quantity: 50, order_type: "MARKET", product: "D" },
    });
    return;
  }

  req.log.warn({ instrument_token, transaction_type, quantity, order_type, price, product },
    "⚠️  PLACING REAL MONEY ORDER");

  try {
    const orderPayload = {
      quantity: Number(quantity),
      product,
      validity: "DAY",
      price: Number(price),
      tag,
      instrument_token,
      order_type,
      transaction_type,
      disclosed_quantity: 0,
      trigger_price: Number(trigger_price),
      is_amo: false,
    };

    const data = await upstoxPost("/order/place", orderPayload);
    req.log.info({ data, orderPayload }, "Order placed successfully");
    res.json({ ok: true, order: data, placed_at: new Date().toISOString() });
  } catch (err) {
    req.log.error({ err }, "Order placement failed");
    res.status(500).json({ error: String(err) });
  }
});

// GET /api/trading/orders — get today's order book
router.get("/trading/orders", async (req, res): Promise<void> => {
  try {
    const data = await upstoxGet("/order/retrieve-all");
    res.json(data);
  } catch (err) {
    req.log.error({ err }, "Order book fetch failed");
    res.status(500).json({ error: String(err) });
  }
});

// GET /api/trading/order/:orderId — get specific order details
router.get("/trading/order/:orderId", async (req, res): Promise<void> => {
  try {
    const data = await upstoxGet("/order/history", { order_id: req.params.orderId });
    res.json(data);
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

// DELETE /api/trading/order/:orderId — cancel a pending order
router.delete("/trading/order/:orderId", async (req, res): Promise<void> => {
  const { orderId } = req.params;
  req.log.warn({ orderId }, "Cancelling order");
  try {
    const data = await upstoxDelete("/order/cancel", { order_id: orderId });
    res.json({ ok: true, cancelled: data });
  } catch (err) {
    req.log.error({ err }, "Order cancel failed");
    res.status(500).json({ error: String(err) });
  }
});

// POST /api/trading/order/modify — modify a pending order
router.post("/trading/order/modify", async (req, res): Promise<void> => {
  const { order_id, quantity, price, order_type, trigger_price, validity } = req.body as Record<string, unknown>;
  try {
    const data = await upstoxPost("/order/modify", { order_id, quantity, price, order_type, trigger_price, validity });
    res.json({ ok: true, modified: data });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// POSITIONS & PORTFOLIO
// ─────────────────────────────────────────────────────────────────────────────

// GET /api/trading/positions — live F&O positions with MTM
router.get("/trading/positions", async (req, res): Promise<void> => {
  try {
    const data = await upstoxGet("/portfolio/short-term-positions");
    res.json(data);
  } catch (err) {
    req.log.error({ err }, "Positions fetch failed");
    res.status(500).json({ error: String(err) });
  }
});

// GET /api/trading/holdings — long-term equity holdings
router.get("/trading/holdings", async (req, res): Promise<void> => {
  try {
    const data = await upstoxGet("/portfolio/long-term-holdings");
    res.json(data);
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

// GET /api/trading/trades — trades executed today
router.get("/trading/trades", async (req, res): Promise<void> => {
  try {
    const data = await upstoxGet("/order/trades/get-trades-for-day");
    res.json(data);
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// NIFTYEDGE SIGNAL-BASED TRADING HELPERS
// ─────────────────────────────────────────────────────────────────────────────

// POST /api/trading/signal-order
// Uses the current NiftyEdge signal to auto-place a CE or PE option order.
// ⚠️  PLACES REAL MONEY — REVIEW SIGNAL BEFORE CALLING
// Body: { lots: 1, product: "D", expiry: "2025-01-30" }
router.post("/trading/signal-order", async (req, res): Promise<void> => {
  const { lots = 1, product = "D", expiry, instrument_token } = req.body as {
    lots?: number;
    product?: string;
    expiry?: string;
    instrument_token?: string;
  };

  if (!instrument_token) {
    res.status(400).json({
      error: "Provide instrument_token for the option to trade",
      hint: "Get it from GET /api/trading/option-chain?expiry=YYYY-MM-DD, find your strike, copy its instrument_key",
      example_body: { lots: 3, product: "D", instrument_token: "NSE_FO|151063", expiry: "2025-01-30" },
    });
    return;
  }

  const LOT_SIZE = 50;
  const quantity = lots * LOT_SIZE;

  req.log.warn({ lots, quantity, product, instrument_token }, "⚠️  SIGNAL-BASED REAL ORDER");

  try {
    const data = await upstoxPost("/order/place", {
      quantity,
      product,
      validity: "DAY",
      price: 0,
      tag: "niftyedge-signal",
      instrument_token,
      order_type: "MARKET",
      transaction_type: "BUY",
      disclosed_quantity: 0,
      trigger_price: 0,
      is_amo: false,
    });
    req.log.info({ data }, "Signal order placed");
    res.json({ ok: true, order: data, quantity, lots, instrument_token, placed_at: new Date().toISOString() });
  } catch (err) {
    req.log.error({ err }, "Signal order failed");
    res.status(500).json({ error: String(err) });
  }
});

// GET /api/trading/brokerage?instrument_token=...&quantity=50&price=110&transaction_type=BUY
// Calculate brokerage before placing
router.get("/trading/brokerage", async (req, res): Promise<void> => {
  const { instrument_token, quantity, price, transaction_type, product = "D", order_type = "MARKET" } = req.query as Record<string, string>;
  try {
    const data = await upstoxGet("/charges/brokerage", { instrument_token, quantity, price, transaction_type, product, order_type });
    res.json(data);
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

export default router;
