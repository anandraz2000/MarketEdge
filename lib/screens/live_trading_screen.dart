import 'dart:async';
import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../services/upstox_auth_service.dart';

class LiveTradingScreen extends StatefulWidget {
  const LiveTradingScreen({super.key});
  @override
  State<LiveTradingScreen> createState() => _LiveTradingScreenState();
}

class _LiveTradingScreenState extends State<LiveTradingScreen> {
  bool _authenticated = false;
  bool _loading = true;
  String? _tokenExpiry;
  Timer? _checkTimer;

  @override
  void initState() {
    super.initState();
    _checkAuth();
    _checkTimer = Timer.periodic(const Duration(seconds: 5), (_) => _checkAuth());
  }

  @override
  void dispose() { _checkTimer?.cancel(); super.dispose(); }

  Future<void> _checkAuth() async {
    try {
      final s = await UpstoxAuthService.getStatus();
      if (mounted) setState(() {
        _authenticated = s['authenticated'] == true;
        _tokenExpiry   = s['expires_at'] as String?;
        _loading       = false;
      });
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _openLogin() async {
    try {
      await UpstoxAuthService.openLogin();
      // After browser, poll until token appears
      for (int i = 0; i < 60; i++) {
        await Future.delayed(const Duration(seconds: 2));
        await _checkAuth();
        if (_authenticated) break;
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Login failed: $e'), backgroundColor: AppTheme.red));
    }
  }

  Future<void> _logout() async {
    await UpstoxAuthService.logout();
    await _checkAuth();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.bg,
    appBar: AppBar(
      title: Row(children: [
        const Text('LIVE TRADING'),
        const SizedBox(width: 8),
        Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          color: _authenticated ? AppTheme.green.withOpacity(0.2) : Colors.transparent,
          child: Text(_authenticated ? '● CONNECTED' : '○ DISCONNECTED',
            style: TextStyle(color: _authenticated ? AppTheme.green : AppTheme.muted,
              fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1))),
      ]),
      actions: [
        if (_authenticated) IconButton(icon: const Icon(Icons.logout, size: 18, color: AppTheme.muted),
          onPressed: _logout, tooltip: 'Disconnect Upstox'),
      ],
    ),
    body: _loading
      ? const Center(child: CircularProgressIndicator(color: AppTheme.blue))
      : _authenticated ? _connectedView() : _loginView(),
  );

  Widget _loginView() => Center(child: Padding(padding: const EdgeInsets.all(28),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.account_balance, color: AppTheme.blue, size: 52),
      const SizedBox(height: 20),
      const Text('Connect Upstox', style: TextStyle(color: AppTheme.text, fontSize: 18, fontWeight: FontWeight.w900)),
      const SizedBox(height: 10),
      const Text(
        'Login with your Upstox account once every morning.\n'
        'After login, the auto-trader starts automatically.',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppTheme.muted, fontSize: 12, height: 1.6)),
      const SizedBox(height: 28),
      SizedBox(width: double.infinity,
        child: ElevatedButton.icon(
          icon: const Icon(Icons.open_in_browser, size: 20),
          label: const Text('OPEN UPSTOX LOGIN', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 1)),
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.blue,
            foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16),
            shape: const RoundedRectangleBorder()),
          onPressed: _openLogin)),
      const SizedBox(height: 16),
      Container(padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
        child: const Column(children: [
          Text('WHAT HAPPENS AFTER LOGIN', style: TextStyle(color: AppTheme.muted, fontSize: 9, letterSpacing: 1.5)),
          SizedBox(height: 8),
          _InfoRow(icon: Icons.query_stats, text: 'Fetches live Nifty 50 price'),
          SizedBox(height: 6),
          _InfoRow(icon: Icons.tune, text: 'Auto-selects ATM±100 CE/PE strikes'),
          SizedBox(height: 6),
          _InfoRow(icon: Icons.play_arrow, text: 'Engine starts — polls every 5 minutes'),
          SizedBox(height: 6),
          _InfoRow(icon: Icons.stop_circle, text: 'Auto squares off at 3:20 PM'),
        ])),
    ])));

  Widget _connectedView() => ListView(padding: const EdgeInsets.all(16), children: [
    Container(padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppTheme.green.withOpacity(0.08),
        border: Border.all(color: AppTheme.green.withOpacity(0.5))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.check_circle, color: AppTheme.green, size: 18),
          SizedBox(width: 8),
          Text('Upstox Connected', style: TextStyle(color: AppTheme.green, fontSize: 14, fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 8),
        if (_tokenExpiry != null)
          Text('Session valid until: $_tokenExpiry',
            style: const TextStyle(color: AppTheme.muted, fontSize: 11)),
        const SizedBox(height: 4),
        const Text('Auto-trader has started automatically.',
          style: TextStyle(color: AppTheme.muted, fontSize: 11)),
      ])),
    const SizedBox(height: 16),
    const Text('Go to the AUTO-TRADER tab to see live engine status.',
      textAlign: TextAlign.center,
      style: TextStyle(color: AppTheme.muted, fontSize: 12)),
    const SizedBox(height: 24),
    Container(padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('SESSION INFO', style: TextStyle(color: AppTheme.muted, fontSize: 9, letterSpacing: 2, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        _infoTile('Broker', 'Upstox'),
        _infoTile('Product', 'MIS (Intraday)'),
        _infoTile('Auto sq-off', '3:20 PM IST'),
        _infoTile('Daily token', 'Resets at end of day'),
      ])),
    const SizedBox(height: 20),
    OutlinedButton.icon(
      icon: const Icon(Icons.logout, size: 16),
      label: const Text('Disconnect Upstox'),
      style: OutlinedButton.styleFrom(foregroundColor: AppTheme.muted,
        side: const BorderSide(color: AppTheme.border),
        shape: const RoundedRectangleBorder()),
      onPressed: _logout),
  ]);

  Widget _infoTile(String lbl, String val) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(children: [
      SizedBox(width: 120, child: Text(lbl, style: const TextStyle(color: AppTheme.muted, fontSize: 11))),
      Text(val, style: const TextStyle(color: AppTheme.text, fontSize: 11, fontWeight: FontWeight.w700)),
    ]));
}

class _InfoRow extends StatelessWidget {
  final IconData icon; final String text;
  const _InfoRow({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) => Row(children: [
    Icon(icon, color: AppTheme.blue, size: 14),
    const SizedBox(width: 8),
    Text(text, style: const TextStyle(color: AppTheme.text, fontSize: 11)),
  ]);
}
