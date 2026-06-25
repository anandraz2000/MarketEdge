import 'package:flutter/material.dart';
import '../config/theme.dart';

class LoginScreen extends StatefulWidget {
  final Function(Map<String, dynamic> user) onLogin;
  const LoginScreen({super.key, required this.onLogin});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  static const _demoAccounts = [
    {'email': 'nano@demo.in',  'name': 'Nano User',   'plan': 'Nano',   'emoji': '⚡', 'lots': 1},
    {'email': 'micro@demo.in', 'name': 'Micro User',  'plan': 'Micro',  'emoji': '🌱', 'lots': 2},
    {'email': 'bronze@demo.in','name': 'Bronze User', 'plan': 'Bronze', 'emoji': '🥉', 'lots': 3},
    {'email': 'silver@demo.in','name': 'Silver User', 'plan': 'Silver', 'emoji': '🥈', 'lots': 5},
    {'email': 'gold@demo.in',  'name': 'Gold User',   'plan': 'Gold',   'emoji': '🥇', 'lots': 7},
    {'email': 'plat@demo.in',  'name': 'Plat User',   'plan': 'Platinum','emoji': '💎', 'lots': 10},
    {'email': 'elite@demo.in', 'name': 'Elite User',  'plan': 'Elite',  'emoji': '👑', 'lots': 15},
    {'email': 'ultra@demo.in', 'name': 'Ultra User',  'plan': 'Ultra',  'emoji': '🔥', 'lots': 25},
  ];

  static const _allUsers = {
    'nano@demo.in':  {'name': 'Nano User',   'plan': 'Nano',    'emoji': '⚡', 'lots': 1},
    'micro@demo.in': {'name': 'Micro User',  'plan': 'Micro',   'emoji': '🌱', 'lots': 2},
    'bronze@demo.in':{'name': 'Bronze User', 'plan': 'Bronze',  'emoji': '🥉', 'lots': 3},
    'silver@demo.in':{'name': 'Silver User', 'plan': 'Silver',  'emoji': '🥈', 'lots': 5},
    'gold@demo.in':  {'name': 'Gold User',   'plan': 'Gold',    'emoji': '🥇', 'lots': 7},
    'plat@demo.in':  {'name': 'Plat User',   'plan': 'Platinum','emoji': '💎', 'lots': 10},
    'elite@demo.in': {'name': 'Elite User',  'plan': 'Elite',   'emoji': '👑', 'lots': 15},
    'ultra@demo.in': {'name': 'Ultra User',  'plan': 'Ultra',   'emoji': '🔥', 'lots': 25},
  };

  Future<void> _login(String email, String password) async {
    setState(() { _loading = true; _error = null; });
    await Future.delayed(const Duration(milliseconds: 600));
    final user = _allUsers[email.toLowerCase().trim()];
    if (user != null && password == 'demo123') {
      widget.onLogin({...user, 'email': email});
    } else {
      setState(() { _error = 'Invalid email or password'; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg      = isDark ? AppTheme.bg      : AppTheme.lightBg;
    final surface = isDark ? AppTheme.surface  : AppTheme.lightSurface;
    final border  = isDark ? AppTheme.border   : AppTheme.lightBorder;
    final text    = isDark ? AppTheme.text     : AppTheme.lightText;
    final muted   = isDark ? AppTheme.muted    : AppTheme.lightMuted;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: 40),
            // Logo
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: 40, height: 40,
                decoration: const BoxDecoration(color: AppTheme.blue),
                alignment: Alignment.center,
                child: const Text('N', style: TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22))),
              const SizedBox(width: 12),
              Text('NIFTYEDGE', style: TextStyle(
                color: text, fontSize: 22,
                fontWeight: FontWeight.w900, letterSpacing: 2)),
            ]),
            const SizedBox(height: 8),
            Text('SUBSCRIBER LOGIN',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 11, letterSpacing: 3)),
            const SizedBox(height: 40),

            // Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: surface,
                border: Border.all(color: border)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                // Email field
                Text('EMAIL', style: TextStyle(color: muted, fontSize: 10, letterSpacing: 2)),
                const SizedBox(height: 6),
                Container(
                  decoration: BoxDecoration(border: Border.all(color: border)),
                  child: TextField(
                    controller: _emailCtrl,
                    style: TextStyle(color: text, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'you@example.com',
                      hintStyle: TextStyle(color: muted),
                      prefixIcon: Icon(Icons.mail_outline, color: muted, size: 18),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      filled: true,
                      fillColor: surface,
                    ),
                    keyboardType: TextInputType.emailAddress,
                  ),
                ),
                const SizedBox(height: 16),

                // Password field
                Text('PASSWORD', style: TextStyle(color: muted, fontSize: 10, letterSpacing: 2)),
                const SizedBox(height: 6),
                Container(
                  decoration: BoxDecoration(border: Border.all(color: border)),
                  child: TextField(
                    controller: _passCtrl,
                    obscureText: _obscure,
                    style: TextStyle(color: text, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: '••••••••',
                      hintStyle: TextStyle(color: muted),
                      prefixIcon: Icon(Icons.lock_outline, color: muted, size: 18),
                      suffixIcon: GestureDetector(
                        onTap: () => setState(() => _obscure = !_obscure),
                        child: Icon(
                          _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          color: muted, size: 18)),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      filled: true,
                      fillColor: surface,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                if (_error != null)
                  Text(_error!, style: const TextStyle(color: AppTheme.red, fontSize: 12)),
                const SizedBox(height: 16),

                // Sign in button
                GestureDetector(
                  onTap: _loading ? null : () => _login(_emailCtrl.text, _passCtrl.text),
                  child: Container(
                    height: 48,
                    color: AppTheme.green,
                    alignment: Alignment.center,
                    child: _loading
                      ? const SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                      : const Text('SIGN IN', style: TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.w900,
                          fontSize: 13, letterSpacing: 2)),
                  ),
                ),
                const SizedBox(height: 24),

                // Demo divider
                Row(children: [
                  Expanded(child: Container(height: 1, color: border)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text('DEMO ACCOUNTS',
                      style: TextStyle(color: muted, fontSize: 10, letterSpacing: 2))),
                  Expanded(child: Container(height: 1, color: border)),
                ]),
                const SizedBox(height: 12),

                // 1-click demo logins (show first 3 tiers)
                ..._demoAccounts.take(3).map((acc) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GestureDetector(
                    onTap: () => _login(acc['email'] as String, 'demo123'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: border),
                        color: surface),
                      child: Row(children: [
                        const Icon(Icons.electric_bolt,
                          color: AppTheme.blue, size: 14),
                        const SizedBox(width: 8),
                        Text(
                          '${acc['emoji']} ${acc['plan']} Demo',
                          style: TextStyle(
                            color: _planColor(acc['plan'] as String),
                            fontWeight: FontWeight.w700,
                            fontSize: 13)),
                        const Spacer(),
                        Text('1-click login',
                          style: TextStyle(color: muted, fontSize: 11)),
                      ]),
                    ),
                  ),
                )),

                // Show all button
                GestureDetector(
                  onTap: _showAllDemo,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    child: Text('Show all 8 plans →',
                      style: TextStyle(color: AppTheme.blue, fontSize: 12)),
                  ),
                ),

                const SizedBox(height: 8),
                Text('All demo accounts use password: demo123',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted, fontSize: 11)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  void _showAllDemo() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg     = isDark ? AppTheme.bg      : AppTheme.lightBg;
    final surface= isDark ? AppTheme.surface  : AppTheme.lightSurface;
    final border = isDark ? AppTheme.border   : AppTheme.lightBorder;
    final text   = isDark ? AppTheme.text     : AppTheme.lightText;
    final muted  = isDark ? AppTheme.muted    : AppTheme.lightMuted;

    showModalBottomSheet(
      context: context,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(),
      builder: (_) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('ALL DEMO ACCOUNTS',
            style: TextStyle(color: text, fontSize: 11,
              fontWeight: FontWeight.w900, letterSpacing: 2)),
          const SizedBox(height: 16),
          ..._demoAccounts.map((acc) => GestureDetector(
            onTap: () {
              Navigator.pop(context);
              _login(acc['email'] as String, 'demo123');
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(border: Border.all(color: border)),
              child: Row(children: [
                Text('${acc['emoji']}  ${acc['plan']} Demo',
                  style: TextStyle(
                    color: _planColor(acc['plan'] as String),
                    fontWeight: FontWeight.w700,
                    fontSize: 13)),
                const Spacer(),
                Text('${acc['lots']} lots',
                  style: TextStyle(color: muted, fontSize: 11)),
                const SizedBox(width: 12),
                Text('1-click →',
                  style: const TextStyle(color: AppTheme.blue, fontSize: 11)),
              ]),
            ),
          )),
        ]),
      ),
    );
  }

  Color _planColor(String plan) {
    switch (plan) {
      case 'Gold':     return AppTheme.gold;
      case 'Platinum': return const Color(0xFF94A3B8);
      case 'Elite':    return const Color(0xFFAB8BFF);
      case 'Ultra':    return AppTheme.red;
      default:         return AppTheme.blue;
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }
}
