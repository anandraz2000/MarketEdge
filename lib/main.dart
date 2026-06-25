import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'config/theme.dart';
import 'screens/dashboard_screen.dart';
import 'screens/signals_screen.dart';
import 'screens/auto_trader_screen.dart';
import 'screens/paper_trade_screen.dart';
import 'screens/backtest_screen.dart';
import 'screens/live_trading_screen.dart';
import 'screens/plans_screen.dart';
import 'screens/login_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const NiftyEdgeApp());
}

class NiftyEdgeApp extends StatefulWidget {
  const NiftyEdgeApp({super.key});

  static _NiftyEdgeAppState? of(BuildContext context) =>
      context.findAncestorStateOfType<_NiftyEdgeAppState>();

  @override
  State<NiftyEdgeApp> createState() => _NiftyEdgeAppState();
}

class _NiftyEdgeAppState extends State<NiftyEdgeApp> {
  ThemeMode _themeMode = ThemeMode.dark;

  void toggleTheme() =>
      setState(() => _themeMode =
          _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);

  bool get isDark => _themeMode == ThemeMode.dark;

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
    ));
    return MaterialApp(
      title: 'NiftyEdge',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _themeMode,
      debugShowCheckedModeBanner: false,
      home: const _HomeShell(),
    );
  }
}

class _HomeShell extends StatefulWidget {
  const _HomeShell();
  @override
  State<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<_HomeShell> {
  int _idx = 2; // start on AUTO-TRADER tab
  Map<String, dynamic>? _user;

  static const _tabs = [
    _TabItem(icon: Icons.bar_chart,        label: 'Dashboard'),
    _TabItem(icon: Icons.notifications,    label: 'Signals'),
    _TabItem(icon: Icons.electric_bolt,    label: 'Auto Trader'),
    _TabItem(icon: Icons.science_outlined, label: 'Paper Trade'),
    _TabItem(icon: Icons.history,          label: 'Backtest'),
    _TabItem(icon: Icons.account_balance,  label: 'Live Trade'),
    _TabItem(icon: Icons.workspace_premium,label: 'Plans'),
  ];

  List<Widget> get _screens => [
    const DashboardScreen(),
    const SignalsScreen(),
    const AutoTraderScreen(),
    const PaperTradeScreen(),
    const BacktestScreen(),
    const LiveTradingScreen(),
    const PlansScreen(),
  ];

  void _handleLogin(Map<String, dynamic> user) {
    setState(() { _user = user; });
    Navigator.of(context).pop();
  }

  void _openLogin() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => LoginScreen(onLogin: _handleLogin),
    ));
  }

  void _logout() {
    setState(() { _user = null; });
  }

  @override
  Widget build(BuildContext context) {
    final appState = NiftyEdgeApp.of(context);
    final isDark   = appState?.isDark ?? true;
    final bg      = isDark ? AppTheme.bg      : AppTheme.lightBg;
    final surface = isDark ? AppTheme.surface  : AppTheme.lightSurface;
    final borderC = isDark ? AppTheme.border   : AppTheme.lightBorder;
    final textC   = isDark ? AppTheme.text     : AppTheme.lightText;
    final mutedC  = isDark ? AppTheme.muted    : AppTheme.lightMuted;

    return Scaffold(
      backgroundColor: bg,
      body: Column(children: [
        // App header
        Container(
          color: bg,
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 8,
            left: 16, right: 16, bottom: 10),
          child: Row(children: [
            // Logo
            Container(
              width: 28, height: 28,
              decoration: const BoxDecoration(color: AppTheme.blue),
              alignment: Alignment.center,
              child: const Text('N',
                style: TextStyle(color: Colors.white,
                  fontWeight: FontWeight.w900, fontSize: 16))),
            const SizedBox(width: 10),
            Text('NiftyEdge',
              style: TextStyle(color: textC, fontSize: 17,
                fontWeight: FontWeight.w900, letterSpacing: 1)),
            const Spacer(),

            // Theme toggle
            GestureDetector(
              onTap: () => appState?.toggleTheme(),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  border: Border.all(color: borderC),
                  color: surface),
                child: Icon(
                  isDark ? Icons.wb_sunny_outlined : Icons.nightlight_round,
                  color: isDark ? AppTheme.gold : AppTheme.blue,
                  size: 16),
              ),
            ),
            const SizedBox(width: 8),

            // Login / Profile button
            GestureDetector(
              onTap: _user != null ? _showProfileMenu : _openLogin,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  border: Border.all(color: _user != null ? AppTheme.green : AppTheme.blue),
                  color: _user != null
                    ? AppTheme.green.withOpacity(0.1)
                    : AppTheme.blue.withOpacity(0.1)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(
                    _user != null ? Icons.person : Icons.login,
                    color: _user != null ? AppTheme.green : AppTheme.blue,
                    size: 14),
                  const SizedBox(width: 4),
                  Text(
                    _user != null
                      ? '${_user!['emoji']} ${_user!['plan']}'
                      : 'LOGIN',
                    style: TextStyle(
                      color: _user != null ? AppTheme.green : AppTheme.blue,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1)),
                ]),
              ),
            ),
          ]),
        ),
        Container(height: 1, color: borderC),

        // Page content
        Expanded(
          child: IndexedStack(index: _idx, children: _screens),
        ),
      ]),

      // Bottom navigation
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: surface,
          border: Border(top: BorderSide(color: borderC))),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 56,
            child: Row(
              children: List.generate(_tabs.length, (i) {
                final selected = i == _idx;
                final t = _tabs[i];
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _idx = i),
                    behavior: HitTestBehavior.opaque,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(t.icon,
                          size: 18,
                          color: selected ? AppTheme.blue : mutedC),
                        const SizedBox(height: 3),
                        Text(t.label,
                          style: TextStyle(
                            fontSize: 7,
                            fontWeight: selected
                              ? FontWeight.w800 : FontWeight.w500,
                            color: selected ? AppTheme.blue : mutedC,
                            letterSpacing: 0.3)),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  void _showProfileMenu() {
    final isDark  = NiftyEdgeApp.of(context)?.isDark ?? true;
    final surface = isDark ? AppTheme.surface : AppTheme.lightSurface;
    final borderC = isDark ? AppTheme.border  : AppTheme.lightBorder;
    final textC   = isDark ? AppTheme.text    : AppTheme.lightText;
    final mutedC  = isDark ? AppTheme.muted   : AppTheme.lightMuted;

    showModalBottomSheet(
      context: context,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${_user!['emoji']} ${_user!['name']}',
              style: TextStyle(color: textC,
                fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(_user!['email'] as String,
              style: TextStyle(color: mutedC, fontSize: 12)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              color: AppTheme.green.withOpacity(0.1),
              child: Text('${_user!['plan']} Plan · ${_user!['lots']} lots',
                style: const TextStyle(
                  color: AppTheme.green,
                  fontSize: 12, fontWeight: FontWeight.w700))),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () { Navigator.pop(context); _logout(); },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  border: Border.all(color: borderC)),
                alignment: Alignment.center,
                child: const Text('SIGN OUT',
                  style: TextStyle(
                    color: AppTheme.red,
                    fontWeight: FontWeight.w900,
                    fontSize: 12, letterSpacing: 2)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _TabItem {
  final IconData icon;
  final String label;
  const _TabItem({required this.icon, required this.label});
}
