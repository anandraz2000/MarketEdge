import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/signal.dart';
import '../services/api_service.dart';
import '../widgets/stat_tile.dart';

class SignalsScreen extends StatefulWidget {
  const SignalsScreen({super.key});
  @override
  State<SignalsScreen> createState() => _SignalsScreenState();
}

class _SignalsScreenState extends State<SignalsScreen> with SingleTickerProviderStateMixin {
  Performance? _perf;
  List<SignalHistoryItem> _history = [];
  bool _loading = true;
  String? _error;
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([ApiService.getPerformance(), ApiService.getSignalHistory()]);
      if (mounted) setState(() {
        _perf = results[0] as Performance;
        _history = results[1] as List<SignalHistoryItem>;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.bg,
    appBar: AppBar(
      title: const Text('SIGNALS'),
      bottom: TabBar(
        controller: _tab,
        labelColor: AppTheme.green,
        unselectedLabelColor: AppTheme.muted,
        indicatorColor: AppTheme.green,
        indicatorSize: TabBarIndicatorSize.label,
        tabs: const [Tab(text: 'PERFORMANCE'), Tab(text: 'HISTORY')],
      ),
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
            ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.error_outline, color: AppTheme.red, size: 36),
                const SizedBox(height: 8),
                Text(_error!, style: const TextStyle(color: AppTheme.muted, fontSize: 11), textAlign: TextAlign.center),
                const SizedBox(height: 12),
                ElevatedButton(onPressed: _load, child: const Text('RETRY')),
              ]))
            : TabBarView(controller: _tab, children: [
                _buildPerformance(),
                _buildHistory(),
              ]),
  );

  Widget _buildPerformance() {
    final p = _perf!;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(12), children: [
        const SectionHeader(title: 'Strategy Performance (Last 12M)'),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6, crossAxisSpacing: 6, childAspectRatio: 2.2,
          children: [
            StatTile(label: 'Total Trades', value: '${p.totalTrades}', icon: Icons.swap_horiz),
            StatTile(label: 'Win Rate', value: '${p.winRate.toStringAsFixed(1)}%',
                valueColor: p.winRate >= 55 ? AppTheme.green : AppTheme.red),
            StatTile(label: 'Total P&L', value: '₹${(p.totalPnl / 1000).toStringAsFixed(1)}K',
                valueColor: p.totalPnl >= 0 ? AppTheme.green : AppTheme.red),
            StatTile(label: 'CAGR', value: '${p.cagr.toStringAsFixed(1)}%',
                valueColor: p.cagr >= 15 ? AppTheme.green : AppTheme.gold),
            StatTile(label: 'Sharpe Ratio', value: p.sharpe.toStringAsFixed(2),
                valueColor: p.sharpe >= 1 ? AppTheme.green : AppTheme.gold),
            StatTile(label: 'Max Drawdown', value: '-${p.maxDrawdown.toStringAsFixed(1)}%',
                valueColor: p.maxDrawdown > 20 ? AppTheme.red : AppTheme.gold),
            StatTile(label: 'Profit Factor', value: p.profitFactor.toStringAsFixed(2),
                valueColor: p.profitFactor >= 1.5 ? AppTheme.green : AppTheme.gold),
            StatTile(label: 'Avg Profit', value: '₹${p.avgProfit.toStringAsFixed(0)}',
                valueColor: AppTheme.green),
          ],
        ),
        const SizedBox(height: 16),
        const SectionHeader(title: 'Signal Conditions'),
        const SizedBox(height: 8),
        _conditionTile('BUY CE (Bullish)', [
          'SuperTrend = BULLISH (green)', 'Price > SMA 50',
          'RSI 40-70 (momentum zone)', 'MACD line above signal',
          'VIX < 25 (low fear)', 'Bull score ≥ 3/5',
        ], AppTheme.green),
        const SizedBox(height: 6),
        _conditionTile('BUY PE (Bearish)', [
          'SuperTrend = BEARISH (red)', 'Price < SMA 50',
          'RSI 30-60 (downtrend zone)', 'MACD line below signal',
          'VIX < 25 (not panic spike)', 'Bear score ≥ 3/5',
        ], AppTheme.red),
        const SizedBox(height: 6),
        _conditionTile('HOLD (No Trade)', [
          'Mixed/conflicting signals', 'VIX ≥ 25 (volatility spike)',
          'SuperTrend vs SMA disagree', 'RSI in extreme zones',
          'No clear momentum direction',
        ], AppTheme.gold),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('TRADE PARAMETERS', style: TextStyle(color: AppTheme.muted, fontSize: 9, letterSpacing: 2)),
            SizedBox(height: 8),
            _KeyVal(k: 'Lot Size', v: '50 shares/lot'),
            _KeyVal(k: 'Default Position', v: '3 lots (150 shares)'),
            _KeyVal(k: 'CE Strike', v: 'ATM + 100 pts  (δ ≈ 0.35)'),
            _KeyVal(k: 'CE Premium target', v: '₹100–120'),
            _KeyVal(k: 'PE Strike', v: 'ATM - 100 pts  (δ ≈ 0.40)'),
            _KeyVal(k: 'PE Premium target', v: '₹130–180'),
            _KeyVal(k: 'Stop Loss', v: '60% premium loss (exit if premium drops to 40%)'),
            _KeyVal(k: 'Time Stop', v: 'Exit after 5 calendar days'),
            _KeyVal(k: 'Op Cost (Tax+Brok)', v: '0.5% per trade'),
          ]),
        ),
      ]),
    );
  }

  Widget _conditionTile(String title, List<String> conds, Color color) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
        color: color.withOpacity(0.06), border: Border.all(color: color.withOpacity(0.4))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
      const SizedBox(height: 8),
      ...conds.map((c) => Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Row(children: [
            Icon(Icons.chevron_right, color: color, size: 14),
            const SizedBox(width: 4),
            Expanded(child: Text(c, style: const TextStyle(color: AppTheme.text, fontSize: 11))),
          ]))),
    ]),
  );

  Widget _buildHistory() {
    if (_history.isEmpty) return const Center(
        child: Text('No signal history', style: TextStyle(color: AppTheme.muted)));
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: _history.length,
        separatorBuilder: (_, __) => const SizedBox(height: 4),
        itemBuilder: (_, i) {
          final s = _history[i];
          final isWin = s.pnl > 0;
          return Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
            child: Row(children: [
              SignalChip(signal: s.signal, optionType: s.optionType, fontSize: 9),
              const SizedBox(width: 8),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${s.date}  ${s.dayOfWeek}',
                    style: const TextStyle(color: AppTheme.muted, fontSize: 10)),
                Text('₹${s.price.toStringAsFixed(0)}  ·  Entry: ₹${s.entryPremium.toStringAsFixed(0)}  →  Exit: ₹${s.exitPremium.toStringAsFixed(0)}',
                    style: const TextStyle(color: AppTheme.text, fontSize: 10)),
              ])),
              PnlText(pnl: s.pnl, fontSize: 13),
              const SizedBox(width: 6),
              Icon(isWin ? Icons.trending_up : Icons.trending_down,
                  color: isWin ? AppTheme.green : AppTheme.red, size: 14),
            ]),
          );
        },
      ),
    );
  }
}

class _KeyVal extends StatelessWidget {
  final String k, v;
  const _KeyVal({required this.k, required this.v});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 160, child: Text(k, style: const TextStyle(color: AppTheme.muted, fontSize: 10))),
      Expanded(child: Text(v, style: const TextStyle(color: AppTheme.text, fontSize: 10, fontWeight: FontWeight.w600))),
    ]),
  );
}
