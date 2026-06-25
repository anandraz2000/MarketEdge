import 'dart:async';
import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../services/auto_trader_service.dart';
import '../models/trading_models.dart';

class AutoTraderScreen extends StatefulWidget {
  const AutoTraderScreen({super.key});
  @override
  State<AutoTraderScreen> createState() => _AutoTraderScreenState();
}

class _AutoTraderScreenState extends State<AutoTraderScreen>
    with TickerProviderStateMixin {
  AutoTraderStatus? _status;
  bool _initialising = true;
  bool _autoStarting = false;
  String? _error;
  Timer? _pollTimer;
  late AnimationController _pulseCtrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.6, end: 1.0).animate(_pulseCtrl);
    _bootSequence();
    _pollTimer = Timer.periodic(const Duration(seconds: 10), (_) => _refreshStatus());
  }

  @override
  void dispose() { _pollTimer?.cancel(); _pulseCtrl.dispose(); super.dispose(); }

  Future<void> _bootSequence() async {
    setState(() { _initialising = true; _error = null; });
    await _refreshStatus();
    if (!mounted) return;
    final s = _status;
    if (s == null || s.running) { if (mounted) setState(() => _initialising = false); return; }

    final authOk = await AutoTraderService.isAuthenticated();
    if (!mounted) return;
    if (!authOk) { setState(() => _initialising = false); return; }

    setState(() { _autoStarting = true; _initialising = false; });
    try {
      await AutoTraderService.smartStart();
      await _refreshStatus();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
    if (mounted) setState(() => _autoStarting = false);
  }

  Future<void> _refreshStatus() async {
    try {
      final s = await AutoTraderService.getStatus();
      if (mounted) setState(() { _status = s; _initialising = false; });
    } catch (e) {
      if (mounted) setState(() { _initialising = false; _error = e.toString(); });
    }
  }

  Future<void> _stop() async {
    final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      backgroundColor: AppTheme.surface,
      title: const Text('Emergency Stop?', style: TextStyle(color: AppTheme.red, fontSize: 14, fontWeight: FontWeight.w900)),
      content: const Text('Stops engine + exits open position at MARKET price.\n\nEngine will auto-restart next morning after OAuth login.',
          style: TextStyle(color: AppTheme.muted, fontSize: 12, height: 1.5)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('CANCEL')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.red),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('STOP & EXIT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
        ),
      ],
    ));
    if (ok != true) return;
    try { await AutoTraderService.stop(exitPosition: true); await _refreshStatus(); }
    catch (e) { if (mounted) setState(() => _error = e.toString()); }
  }

  @override
  Widget build(BuildContext context) {
    if (_initialising) return _fsState(Icons.electric_bolt, AppTheme.blue, 'Initialising…', 'Checking engine status', spin: true);
    if (_autoStarting) return _fsState(Icons.auto_mode, AppTheme.green, 'Auto-Starting Engine',
        'Fetching live Nifty price → selecting strikes → ready…', spin: true);
    final s = _status;
    if (s == null) return _fsState(Icons.cloud_off, AppTheme.muted, 'Cannot Reach Server', _error ?? 'Check API server');
    if (!s.running && !s.authenticated) return _authPrompt();
    if (!s.running) return _idleView();
    return _liveView(s);
  }

  Widget _fsState(IconData ic, Color col, String title, String sub, {bool spin = false}) =>
    Scaffold(backgroundColor: AppTheme.bg, appBar: _bar(false),
      body: Center(child: Padding(padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (spin) SizedBox(width: 52, height: 52, child: CircularProgressIndicator(color: col, strokeWidth: 3))
          else Icon(ic, color: col, size: 52),
          const SizedBox(height: 18),
          Text(title, style: TextStyle(color: col, fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
          const SizedBox(height: 8),
          Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.muted, fontSize: 11, height: 1.5)),
        ]))));

  Widget _authPrompt() => Scaffold(backgroundColor: AppTheme.bg, appBar: _bar(false),
    body: Center(child: Padding(padding: const EdgeInsets.all(28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.lock_clock_outlined, color: AppTheme.gold, size: 48),
        const SizedBox(height: 16),
        const Text('Daily Login Required', style: TextStyle(color: AppTheme.gold, fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        const Text('Connect your Upstox account once every morning.\nThe engine starts automatically right after.',
            textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 12, height: 1.6)),
        const SizedBox(height: 24),
        Container(padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
          child: Column(children: [
            _step('1', 'Go to Live Trading tab'),
            const SizedBox(height: 8), _step('2', 'Tap "OPEN UPSTOX LOGIN"'),
            const SizedBox(height: 8), _step('3', 'Login with your Upstox credentials'),
            const SizedBox(height: 8), _step('★', 'Engine starts automatically'),
          ])),
        const SizedBox(height: 20),
        ElevatedButton.icon(
          icon: const Icon(Icons.refresh, size: 16), label: const Text('Check Again'),
          onPressed: _bootSequence),
        if (_error != null) ...[const SizedBox(height: 10),
          Text(_error!, style: const TextStyle(color: AppTheme.red, fontSize: 9))],
      ]))));

  Widget _idleView() => Scaffold(backgroundColor: AppTheme.bg, appBar: _bar(false),
    body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.pause_circle_outline, color: AppTheme.muted, size: 48),
      const SizedBox(height: 16),
      const Text('Engine Stopped', style: TextStyle(color: AppTheme.muted, fontSize: 15, fontWeight: FontWeight.w800)),
      const SizedBox(height: 20),
      ElevatedButton.icon(icon: const Icon(Icons.refresh, size: 16),
        label: const Text('Re-check & Auto-Start'), onPressed: _bootSequence),
      if (_error != null) ...[const SizedBox(height: 10),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(_error!, textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.red, fontSize: 10)))],
    ])));

  Widget _liveView(AutoTraderStatus s) {
    final pnlCol = s.todayPnl >= 0 ? AppTheme.green : AppTheme.red;
    return Scaffold(backgroundColor: AppTheme.bg, appBar: _bar(true),
      body: RefreshIndicator(onRefresh: _refreshStatus,
        child: ListView(padding: const EdgeInsets.all(14), children: [
          // Running banner
          AnimatedBuilder(animation: _pulse, builder: (_, __) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.green.withOpacity(_pulse.value * 0.08),
              border: Border.all(color: AppTheme.green.withOpacity(_pulse.value * 0.7))),
            child: Row(children: [
              FadeTransition(opacity: _pulse, child: const Icon(Icons.electric_bolt, color: AppTheme.green, size: 15)),
              const SizedBox(width: 8),
              const Text('ENGINE RUNNING — FULLY AUTOMATIC',
                style: TextStyle(color: AppTheme.green, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
              const Spacer(),
              Text(_fmt(s.lastPoll), style: const TextStyle(color: AppTheme.muted, fontSize: 8)),
            ]))),
          const SizedBox(height: 12),
          // Chips
          Wrap(spacing: 8, children: [
            _chip('SIGNAL', s.lastSignal ?? '—', _sigCol(s.lastSignal)),
            _chip('MARKET', s.marketHours ? 'OPEN' : 'CLOSED', s.marketHours ? AppTheme.green : AppTheme.muted),
            _chip('POLL', 'every 5 min', AppTheme.muted),
          ]),
          const SizedBox(height: 12),
          // Stats
          Row(children: [
            Expanded(child: _stat('Day P&L', '${s.todayPnl>=0?"+":""}₹${s.todayPnl.toStringAsFixed(0)}', pnlCol)),
            const SizedBox(width: 6),
            Expanded(child: _stat('Trades', '${s.tradesToday}', AppTheme.blue)),
            const SizedBox(width: 6),
            Expanded(child: _stat('Position', s.currentPosition?.side ?? 'NONE',
              s.currentPosition != null ? AppTheme.gold : AppTheme.muted)),
          ]),
          const SizedBox(height: 10),
          // Position
          if (s.currentPosition != null) AnimatedBuilder(animation: _pulse, builder: (_, __) => Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.gold.withOpacity(0.06),
              border: Border.all(color: AppTheme.gold.withOpacity(_pulse.value * 0.8))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                FadeTransition(opacity: _pulse, child: Container(width: 7, height: 7,
                  decoration: const BoxDecoration(color: AppTheme.gold, shape: BoxShape.circle))),
                const SizedBox(width: 8),
                Text('OPEN ${s.currentPosition!.side} — ${s.currentPosition!.lots} lot(s)',
                  style: const TextStyle(color: AppTheme.gold, fontSize: 12, fontWeight: FontWeight.w900)),
                const Spacer(),
                Text('Since ${_fmt(s.currentPosition!.entryTime)}',
                  style: const TextStyle(color: AppTheme.muted, fontSize: 9)),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                _posInfo('Entry Price', '₹${s.currentPosition!.entryPrice.toStringAsFixed(2)}'),
                const SizedBox(width: 24),
                _posInfo('Order ID', s.currentPosition!.orderId),
              ]),
            ]))),
          const SizedBox(height: 10),
          // Config summary
          Container(padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _lbl('ACTIVE CONFIG'),
              const SizedBox(height: 8),
              Wrap(spacing: 10, runSpacing: 6, children: [
                _cfgChip('${s.config['max_lots'] ?? '—'} Lots'),
                _cfgChip('SL ${s.config['stop_loss_pct'] ?? 40}%'),
                _cfgChip('Max Loss ₹${s.config['max_daily_loss'] ?? '—'}'),
                _cfgChip(s.config['product'] == 'I' ? 'NRML' : 'MIS (Intraday)'),
                _cfgChip('Auto sq-off 3:20 PM'),
              ]),
            ])),
          const SizedBox(height: 16),
          // Stop button
          SizedBox(width: double.infinity, child: ElevatedButton.icon(
            icon: const Icon(Icons.stop_circle_outlined, size: 20),
            label: const Text('🛑  EMERGENCY STOP',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.red,
              foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14),
              shape: const RoundedRectangleBorder()),
            onPressed: _stop)),
          const Center(child: Padding(padding: EdgeInsets.only(top: 4),
            child: Text('Stops engine + exits open position at market price',
              style: TextStyle(color: AppTheme.muted, fontSize: 9)))),
          const SizedBox(height: 16),
          // Audit log
          if (s.log.isNotEmpty) ...[
            _lbl('LIVE AUDIT LOG'),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(color: const Color(0xFF0D1117), border: Border.all(color: AppTheme.border)),
              child: Column(children: s.log.take(50).map(_logRow).toList())),
          ],
          const SizedBox(height: 30),
        ])));
  }

  PreferredSizeWidget _bar(bool running) => AppBar(
    title: Row(children: [
      const Text('AUTO-TRADER'),
      const SizedBox(width: 8),
      Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        color: running ? AppTheme.green.withOpacity(0.2)
            : _autoStarting ? AppTheme.blue.withOpacity(0.2) : Colors.transparent,
        child: Text(running ? '● LIVE' : _autoStarting ? '◌ STARTING' : '○ OFF',
          style: TextStyle(
            color: running ? AppTheme.green : _autoStarting ? AppTheme.blue : AppTheme.muted,
            fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1))),
    ]),
    backgroundColor: running ? AppTheme.green.withOpacity(0.07) : AppTheme.bg,
    actions: [IconButton(icon: const Icon(Icons.refresh, size: 18), onPressed: _bootSequence)],
  );

  Widget _step(String n, String t) => Row(children: [
    Container(width: 20, height: 20, alignment: Alignment.center,
      decoration: BoxDecoration(color: AppTheme.blue.withOpacity(0.2), shape: BoxShape.circle),
      child: Text(n, style: const TextStyle(color: AppTheme.blue, fontSize: 9, fontWeight: FontWeight.w900))),
    const SizedBox(width: 10),
    Expanded(child: Text(t, style: const TextStyle(color: AppTheme.text, fontSize: 11))),
  ]);

  Widget _chip(String lbl, String val, Color col) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: col.withOpacity(0.1), border: Border.all(color: col.withOpacity(0.4))),
    child: Column(children: [
      Text(lbl, style: const TextStyle(color: AppTheme.muted, fontSize: 7, letterSpacing: 1)),
      Text(val, style: TextStyle(color: col, fontSize: 10, fontWeight: FontWeight.w800)),
    ]));

  Widget _stat(String lbl, String val, Color col) => Container(
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(lbl, style: const TextStyle(color: AppTheme.muted, fontSize: 8, letterSpacing: 1)),
      Text(val, style: TextStyle(color: col, fontSize: 14, fontWeight: FontWeight.w900, fontFamily: 'monospace')),
    ]));

  Widget _cfgChip(String t) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: AppTheme.border, borderRadius: BorderRadius.circular(2)),
    child: Text(t, style: const TextStyle(color: AppTheme.muted, fontSize: 9, fontWeight: FontWeight.w700)));

  Widget _posInfo(String lbl, String val) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(lbl, style: const TextStyle(color: AppTheme.muted, fontSize: 8, letterSpacing: 1)),
    Text(val, style: const TextStyle(color: AppTheme.text, fontSize: 10, fontFamily: 'monospace')),
  ]);

  Widget _logRow(AutoTraderLogEntry e) {
    final col = e.level == 'TRADE' ? AppTheme.gold
      : e.level == 'ERROR' ? AppTheme.red
      : e.level == 'WARN' ? Colors.orange : AppTheme.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppTheme.border))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_fmt(e.time), style: const TextStyle(color: AppTheme.muted, fontSize: 8, fontFamily: 'monospace')),
        const SizedBox(width: 6),
        Container(width: 38, padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
          color: col.withOpacity(0.12),
          child: Text(e.level, style: TextStyle(color: col, fontSize: 7, fontWeight: FontWeight.w900), textAlign: TextAlign.center)),
        const SizedBox(width: 6),
        Expanded(child: Text(e.msg, style: TextStyle(
          color: e.level == 'TRADE' ? AppTheme.gold : AppTheme.text, fontSize: 9))),
      ]));
  }

  Widget _lbl(String t) => Text(t, style: const TextStyle(color: AppTheme.muted, fontSize: 9, letterSpacing: 2, fontWeight: FontWeight.w700));
  Color _sigCol(String? s) => s == 'BUY CE' ? AppTheme.green : s == 'BUY PE' ? AppTheme.red : AppTheme.muted;
  String _fmt(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}:${dt.second.toString().padLeft(2,'0')}';
    } catch (_) { return '—'; }
  }
}
