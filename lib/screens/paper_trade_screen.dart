import 'package:flutter/material.dart';
import 'dart:async';
import '../config/theme.dart';
import '../models/paper_trade.dart';
import '../services/api_service.dart';
import '../widgets/stat_tile.dart';

class PaperTradeScreen extends StatefulWidget {
  const PaperTradeScreen({super.key});
  @override
  State<PaperTradeScreen> createState() => _PaperTradeScreenState();
}

class _PaperTradeScreenState extends State<PaperTradeScreen> {
  PaperTradeStatus? _status;
  bool _loading = true;
  String? _error;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _load());
  }

  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  Future<void> _load() async {
    try {
      final s = await ApiService.getPaperTradeStatus();
      if (mounted) setState(() { _status = s; _loading = false; _error = null; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _reset() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Reset Paper Trades', style: TextStyle(color: AppTheme.text)),
        content: const Text('This will clear all paper trade history. Continue?',
            style: TextStyle(color: AppTheme.muted)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
              child: const Text('CANCEL', style: TextStyle(color: AppTheme.muted))),
          ElevatedButton(onPressed: () => Navigator.pop(context, true),
              child: const Text('RESET')),
        ],
      ),
    );
    if (confirm == true) {
      await ApiService.resetPaperTrades();
      _load();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.bg,
    appBar: AppBar(
      title: const Text('PAPER TRADE'),
      actions: [
        IconButton(icon: const Icon(Icons.refresh, size: 18), onPressed: _load),
        IconButton(icon: const Icon(Icons.delete_sweep, size: 18), onPressed: _reset,
            tooltip: 'Reset all trades'),
      ],
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
            ? _buildError()
            : RefreshIndicator(onRefresh: _load, child: _buildBody()),
  );

  Widget _buildError() => Center(child: Padding(
    padding: const EdgeInsets.all(24),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.wifi_off, color: AppTheme.red, size: 40),
      const SizedBox(height: 12),
      Text(_error!, style: const TextStyle(color: AppTheme.muted, fontSize: 11), textAlign: TextAlign.center),
      const SizedBox(height: 16),
      ElevatedButton(onPressed: _load, child: const Text('RETRY')),
    ]),
  ));

  Widget _buildBody() {
    final st = _status!;
    return ListView(padding: const EdgeInsets.all(12), children: [
      // ── Data source banner
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
        child: Row(children: [
          DataSourceBadge(source: st.dataSource),
          const SizedBox(width: 8),
          const Expanded(child: Text(
            'Live LTP via Upstox OAuth  ·  Historical signals use real Upstox candle data',
            style: TextStyle(color: AppTheme.muted, fontSize: 9),
          )),
        ]),
      ),
      const SizedBox(height: 10),

      // ── Summary
      Row(children: [
        Expanded(child: StatTile(
          label: 'Total P&L (closed)', value: '₹${st.totalPnl.toStringAsFixed(0)}',
          valueColor: st.totalPnl >= 0 ? AppTheme.green : AppTheme.red,
        )),
        const SizedBox(width: 6),
        Expanded(child: StatTile(label: 'Unrealised MTM',
          value: '₹${st.unrealizedPnl.toStringAsFixed(0)}',
          valueColor: st.unrealizedPnl >= 0 ? AppTheme.green : AppTheme.red,
          sub: st.openTrade != null ? 'On open trade' : 'No open trade',
        )),
      ]),
      const SizedBox(height: 6),
      Row(children: [
        Expanded(child: StatTile(label: 'Win Rate',
          value: '${st.winRate.toStringAsFixed(1)}%',
          valueColor: st.winRate >= 55 ? AppTheme.green : AppTheme.red,
          sub: '${st.wins}W / ${st.losses}L of ${st.totalTrades}',
        )),
        const SizedBox(width: 6),
        Expanded(child: StatTile(label: 'Nifty Spot (live)',
          value: '₹${st.currentNifty.toStringAsFixed(0)}',
          valueColor: AppTheme.blue,
        )),
      ]),

      const SizedBox(height: 14),

      // ── Open trade
      const SectionHeader(title: 'Open Position'),
      const SizedBox(height: 8),
      st.openTrade != null ? _buildOpenTrade(st.openTrade!, st.unrealizedPnl) : _noOpenTrade(),

      const SizedBox(height: 14),

      // ── Closed trades
      SectionHeader(title: 'Closed Trades (${st.closedTrades.length})',
        trailing: st.closedTrades.isNotEmpty
            ? Text('Swipe to see all', style: const TextStyle(color: AppTheme.muted, fontSize: 9))
            : null),
      const SizedBox(height: 8),
      if (st.closedTrades.isEmpty)
        const Center(child: Padding(
          padding: EdgeInsets.all(20),
          child: Text('No closed trades yet.\nTrades auto-enter on BUY signals.',
              textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 12)),
        ))
      else
        ...st.closedTrades.take(30).map(_buildClosedTrade),

      const SizedBox(height: 20),
      // ── How it works
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('HOW PAPER TRADING WORKS', style: TextStyle(color: AppTheme.muted, fontSize: 9, letterSpacing: 2)),
          SizedBox(height: 8),
          _BulletItem('AUTO ENTRY: Opens a CE or PE trade when signal = BUY (3 lots = 150 shares)'),
          _BulletItem('STOP LOSS: Exits if premium drops to 40% of entry (60% premium loss)'),
          _BulletItem('TIME STOP: Auto-closes trade after 5 calendar days (theta decay protection)'),
          _BulletItem('SIGNAL EXIT: Closes on HOLD signal after minimum 1 day in trade'),
          _BulletItem('MTM: Unrealised P&L estimated via delta approximation (delta ≈ 0.50 ATM)'),
          _BulletItem('LOT SIZE: 50 shares × 3 lots = ₹ exposure per trade'),
        ]),
      ),
    ]);
  }

  Widget _buildOpenTrade(PaperTrade t, double unrealizedPnl) {
    final color = t.optionType == 'CE' ? AppTheme.green : AppTheme.red;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            color: color.withOpacity(0.2),
            child: Text('${t.id}  ·  BUY ${t.optionType}',
              style: TextStyle(color: color, fontWeight: FontWeight.w800, fontFamily: 'monospace', fontSize: 13)),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            color: AppTheme.green.withOpacity(0.15),
            child: const Text('OPEN ●', style: TextStyle(color: AppTheme.green, fontSize: 10, fontWeight: FontWeight.w700)),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          _detailBox('Date', t.date),
          const SizedBox(width: 6),
          _detailBox('Regime', t.regime),
          const SizedBox(width: 6),
          _detailBox('Lots', '${t.lots}'),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          _detailBox('Entry Nifty', '₹${t.entryNifty.toStringAsFixed(0)}'),
          const SizedBox(width: 6),
          _detailBox('Entry Premium', '₹${t.entryPremium.toStringAsFixed(0)}'),
          const SizedBox(width: 6),
          _detailBoxColored('MTM P&L', '₹${unrealizedPnl.toStringAsFixed(0)}',
              unrealizedPnl >= 0 ? AppTheme.green : AppTheme.red),
        ]),
      ]),
    );
  }

  Widget _noOpenTrade() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
    child: const Row(children: [
      Icon(Icons.hourglass_empty, color: AppTheme.muted, size: 20),
      SizedBox(width: 10),
      Expanded(child: Text('No open position. Waiting for BUY signal to auto-enter.',
          style: TextStyle(color: AppTheme.muted, fontSize: 11))),
    ]),
  );

  Widget _buildClosedTrade(PaperTrade t) {
    final isWin = (t.pnl ?? 0) > 0;
    final col = isWin ? AppTheme.green : AppTheme.red;
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
      child: Row(children: [
        Container(width: 3, height: 36, color: col),
        const SizedBox(width: 8),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('${t.id}  ·  ${t.optionType}  ·  ${t.lots}lots',
              style: const TextStyle(color: AppTheme.text, fontSize: 11, fontWeight: FontWeight.w700)),
            const SizedBox(width: 6),
            if (t.exitReason != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                color: AppTheme.gold.withOpacity(0.15),
                child: Text(
                  t.exitReason == 'STOP_LOSS' ? 'SL HIT' :
                  t.exitReason == 'TIME_STOP' ? 'TIME ✕' : 'SIGNAL',
                  style: const TextStyle(color: AppTheme.gold, fontSize: 8, fontWeight: FontWeight.w700),
                ),
              ),
          ]),
          Text('${t.date}  ·  Entry ₹${t.entryPremium.toStringAsFixed(0)} → Exit ₹${(t.exitPremium ?? 0).toStringAsFixed(0)}',
            style: const TextStyle(color: AppTheme.muted, fontSize: 9)),
        ])),
        PnlText(pnl: t.pnl ?? 0, fontSize: 13),
      ]),
    );
  }

  Widget _detailBox(String label, String value) => Expanded(child: Container(
    padding: const EdgeInsets.all(6),
    color: AppTheme.bg,
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: AppTheme.muted, fontSize: 8, letterSpacing: 1)),
      Text(value, style: const TextStyle(color: AppTheme.text, fontSize: 11, fontWeight: FontWeight.w700, fontFamily: 'monospace')),
    ]),
  ));

  Widget _detailBoxColored(String label, String value, Color color) => Expanded(child: Container(
    padding: const EdgeInsets.all(6),
    color: AppTheme.bg,
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: AppTheme.muted, fontSize: 8, letterSpacing: 1)),
      Text(value, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700, fontFamily: 'monospace')),
    ]),
  ));
}

class _BulletItem extends StatelessWidget {
  final String text;
  const _BulletItem(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('· ', style: TextStyle(color: AppTheme.green, fontSize: 12, fontWeight: FontWeight.w800)),
      Expanded(child: Text(text, style: const TextStyle(color: AppTheme.text, fontSize: 10, height: 1.4))),
    ]),
  );
}
