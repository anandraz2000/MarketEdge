/// ─────────────────────────────────────────────────────────────────────────────
/// API Config — edit SERVER_IP to match your NiftyEdge server IP or domain
/// ─────────────────────────────────────────────────────────────────────────────
class ApiConfig {
  /// Your NiftyEdge API server address (no trailing slash)
  /// Examples:
  ///   'http://192.168.1.10'        ← local network
  ///   'https://yourapp.replit.app' ← Replit deployed
  static const serverBase = 'http://YOUR_SERVER_IP_HERE';

  static const baseUrl    = '$serverBase/api';

  /// Upstox OAuth redirect URI — must match what is registered in Upstox developer console
  /// Use the deep-link format: niftyedge://auth/callback
  static const redirectUri = 'niftyedge://auth/callback';
}
