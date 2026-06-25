# NiftyEdge — Build APK Instructions

## Prerequisites (one-time setup)

1. Install Flutter SDK: https://docs.flutter.dev/get-started/install
2. Install Android Studio: https://developer.android.com/studio
3. Run: `flutter doctor` — fix any issues shown

## Step 1 — Configure server IP

Open: `lib/config/api_config.dart`

Change this line:
```dart
static const serverBase = 'http://YOUR_SERVER_IP_HERE';
```

To your NiftyEdge server address:
- **Local network**: `'http://192.168.1.10'`  (replace with your server's IP)
- **Replit deployed**: `'https://yourapp.replit.app'`
- **Custom domain**: `'https://niftyedge.yourdomain.com'`

## Step 2 — Configure Upstox Developer Console

In your Upstox Developer App settings, set:
```
Redirect URI: niftyedge://auth/callback
```

Also set in the API server `.env`:
```
UPSTOX_REDIRECT_URI=niftyedge://auth/callback
```

## Step 3 — Build the APK

```bash
# Install dependencies
flutter pub get

# Build debug APK (for testing)
flutter build apk --debug

# Build release APK (for production use)
flutter build apk --release
```

APK output path:
```
build/app/outputs/flutter-apk/app-release.apk
```

## Step 4 — Install on Android phone

**Option A — USB cable:**
```bash
# Enable USB debugging on phone (Settings → Developer Options)
flutter install
```

**Option B — Copy manually:**
```
Transfer build/app/outputs/flutter-apk/app-release.apk to your phone
Tap to install (allow "Install from unknown sources" if prompted)
```

## Daily Usage

1. Open NiftyEdge app  
2. Go to **LIVE TRADING** tab  
3. Tap **"OPEN UPSTOX LOGIN"** → login on Upstox  
4. Switch to **AUTO-TRADER** tab — engine has already started automatically  
5. Done. App trades on its own until 3:20 PM  

## App Tabs

| Tab | What it does |
|-----|-------------|
| DASHBOARD | Live Nifty price, signal, auto-config preview |
| AUTO-TRADER | Engine status, live P&L, audit log, STOP button |
| LIVE TRADING | Upstox OAuth login/logout |

## Important

- **Real money is at risk** — test on paper first
- Daily stop-loss: ₹15,000 (configurable in autotrader.ts)
- Stop-loss per position: 40%
- Auto square-off: 3:20 PM IST (before market close)
- Lots: 3 per trade (configurable)

