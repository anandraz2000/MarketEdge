# NiftyEdge — Nifty 50 Options Auto-Trader

Real-money Nifty 50 options trading app with fully automatic execution via Upstox API.

## Quick Start

1. Edit `lib/config/api_config.dart` — set your server IP
2. `flutter pub get`
3. `flutter build apk --release`
4. Install APK → daily OAuth login → done, trades automatically

## Architecture

```
NiftyEdge Flutter App
├── Dashboard      — Live Nifty price, signals, auto-config
├── Signals        — Latest BUY CE / BUY PE signals with confidence
├── Auto Trader    — Fully automatic engine (ZERO user interaction)
├── Paper Trade    — Risk-free practice mode
├── Backtest       — Historical signal performance
└── Live Trading   — Upstox OAuth login (once per day)
```

## Backend

The `backend/` folder contains the Node.js/TypeScript API server routes:
- `autotrader.ts` — Signal polling, order placement, stop-loss, auto square-off
- `trading.ts`    — Upstox OAuth flow + token management

See `BUILD_APK.md` for full build and setup instructions.
