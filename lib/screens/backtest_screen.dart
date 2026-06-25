import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../config/theme.dart';
import '../models/backtest.dart';
import '../services/api_service.dart';
import '../widgets/stat_tile.dart';

class BacktestScreen extends StatefulWidget {
  const BacktestScreen({super.key});
  @override
  State<BacktestScreen> createState() => _BacktestScreenState();
}

class _BacktestScreenState extends State<BacktestScreen> with SingleTickerProviderStateMixin {
  BacktestSummary? _data;
  bool _loading = true;
  String? _error;
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final d = await ApiService.getBacktestSummary();
      if (mounted) setState(() { _data = d; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.bg,
    appBar: AppBar(
      title: const Text('BACKTEST  ·  MC  ·  WF'),
      actions: [IconButton(icon: const Icon(Icons.refresh, size: 18), onPressed: _load)],
      bottom: TabBar(
        controller: _tab,
        labelColor: AppTheme.green,
        unselectedLabelColor: AppTheme.muted,
        indicatorColor: AppTheme.green,
        indicatorSize: TabBarIndicatorSize.label,
        tabs: const [
          Tab(text: 'BACKTEST'),
          Tab(text: 'MONTE CARLO'),
          Tab(text: 'WALK-FORWARD'),
        ],
      ),
    ),
    body: _loading
        ? _buildLoading()
        : _error != null
            ? _buildError()
            : TabBarView(controller: _tab, children: [
                _buildBacktest(),
                _buildMonteCarlo(),
                _buildWalkForward(),
              ]),
  );

  Widget _buildLoading() => const Center(child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      CircularProgressIndicator(),
      SizedBox(height: 16),
      Text('Running 2-year backtest +\n1,000 Monte Carlo simulations…',
          textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 12)),
    ],
  ));

  Widget _buildError() => Center(child: Padding(
    padding: const EdgeInsets.all(24),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.error_outline, color: AppTheme.red, size: 40),
      const SizedBox(height: 12),
      const Text('Backtest failed', style: TextStyle(color: AppTheme.text, fontSize: 14, fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      Text(_error ?? '', style: const TextStyle(color: AppTheme.muted, fontSize: 10), textAlign: TextAlign.center),
      const SizedBox(height: 16),
      ElevatedButton(onPressed: _load, child: const Text('RETRY')),
    ]),
  ));

  // ────────────────────── TAB 1: BACKTEST ──────────────────────────────────
  Widget _buildBacktest() {
    final s = _data!.stats;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(12), children: [
        // Source badge
        Row(children: [
          DataSourceBadge(source: _data!.dataSource),
          const SizedBox(width: 8),
          const Text('2-Year NiftyEdge Strategy Backtest',
              style: TextStyle(color: AppTheme.muted, fontSize: 10)),
        ]),
        const SizedBox(height: 12),

        // Stats grid
        GridView.count(
          crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6, crossAxisSpacing: 6, childAspectRatio: 2.1,
          children: [
            StatTile(label: 'Total Trades', value: '${s.totalTrades}', icon: Icons.swap_horiz),
            StatTile(label: 'Win Rate', value: '${s.winRate.toStringAsFixed(1)}%',
                valueColor: s.winRate >= 55 ? AppTheme.green : AppTheme.red,
                sub: '${(s.winRate / 100 * s.totalTrades).round()}W / ${((1 - s.winRate / 100) * s.totalTrades).round()}L'),
            StatTile(label: 'CAGR', value: '${s.cagr.toStringAsFixed(1)}%',
                valueColor: s.cagr >= 15 ? AppTheme.green : AppTheme.gold),
            StatTile(label: 'Sharpe Ratio', value: s.sharpe.toStringAsFixed(2),
                valueColor: s.sharpe >= 1 ? AppTheme.green : AppTheme.gold,
                sub: '≥ 1.0 is good'),
            StatTile(label: 'Max Drawdown', value: '-${s.maxDrawdown.toStringAsFixed(1)}%',
                valueColor: s.maxDrawdown > 25 ? AppTheme.red : AppTheme.gold),
            StatTile(label: 'Profit Factor', value: s.profitFactor.toStringAsFixed(2),
                valueColor: s.profitFactor >= 1.5 ? AppTheme.green : AppTheme.gold,
                sub: '≥ 1.5 is good'),
            StatTile(label: 'Total P&L', value: '₹${(s.totalPnl / 1000).toStringAsFixed(1)}K',
                valueColor: s.totalPnl >= 0 ? AppTheme.green : AppTheme.red),
            StatTile(label: 'Avg Profit / Loss',
                value: '₹${s.avgProfit.toStringAsFixed(0)} / -₹${s.avgLoss.abs().toStringAsFixed(0)}',
                valueColor: AppTheme.blue),
          ],
        ),

        const SizedBox(height: 16),
        const SectionHeader(title: 'Strategy Methodology'),
        const SizedBox(height: 8),
        _methodologyCard(),
      ]),
    );
  }

  Widget _methodologyCard() => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
    child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _MRow('Data', 'Upstox historical daily candles (real data)'),
      _MRow('Period', '2 years of Nifty 50 daily OHLCV'),
      _MRow('Signal Engine', 'SuperTrend + SMA50 + RSI + MACD + EMA9/21'),
      _MRow('CE Entry', 'ATM+100 strike · ₹100-120 premium · delta ≈ 0.35'),
      _MRow('PE Entry', 'ATM-100 strike · ₹130-180 premium · delta ≈ 0.40'),
      _MRow('Position Size', '3 lots (150 shares per trade)'),
      _MRow('Stop Loss', '60% premium loss (exit at 40% remaining value)'),
      _MRow('Time Stop', 'Max 5 calendar days per trade'),
      _MRow('Op Cost', '0.5% per trade (tax + Upstox flat ₹20 model)'),
      _MRow('Profit Share', '10% on net profit (above op costs)'),
    ]),
  );

  // ────────────────────── TAB 2: MONTE CARLO ───────────────────────────────
  Widget _buildMonteCarlo() {
    final mc = _data!.mc;
    return ListView(padding: const EdgeInsets.all(12), children: [
      // Summary cards
      GridView.count(
        crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 6, crossAxisSpacing: 6, childAspectRatio: 2.0,
        children: [
          StatTile(label: 'Simulations', value: '${mc.simulations.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ",")}',
              icon: Icons.bar_chart),
          StatTile(label: 'Prob. of Profit', value: '${mc.probProfit.toStringAsFixed(1)}%',
              valueColor: mc.probProfit >= 60 ? AppTheme.green : AppTheme.gold),
          StatTile(label: 'Median P&L', value: '₹${(mc.medianFinalPnl / 1000).toStringAsFixed(1)}K',
              valueColor: mc.medianFinalPnl >= 0 ? AppTheme.green : AppTheme.red),
          StatTile(label: 'Expected CAGR', value: '${mc.expectedCagr.toStringAsFixed(1)}%',
              valueColor: mc.expectedCagr >= 15 ? AppTheme.green : AppTheme.gold),
        ],
      ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: StatTile(label: 'P5 (Worst 5%)',
            value: '₹${(mc.p5FinalPnl / 1000).toStringAsFixed(1)}K',
            valueColor: mc.p5FinalPnl >= 0 ? AppTheme.green : AppTheme.red)),
        const SizedBox(width: 6),
        Expanded(child: StatTile(label: 'P95 (Best 5%)',
            value: '₹${(mc.p95FinalPnl / 1000).toStringAsFixed(1)}K',
            valueColor: AppTheme.green)),
      ]),
      const SizedBox(height: 16),

      // Paths chart
      if (mc.samplePaths.isNotEmpty) ...[
        const SectionHeader(title: 'Monte Carlo P&L Paths (Sample)'),
        const SizedBox(height: 8),
        Container(
          height: 220,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
          child: _buildMonteCarloChart(mc),
        ),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _legend(AppTheme.green, 'P95 (Best)'),
          const SizedBox(width: 16),
          _legend(AppTheme.blue, 'Median'),
          const SizedBox(width: 16),
          _legend(AppTheme.red, 'P5 (Worst)'),
        ]),
        const SizedBox(height: 14),
      ],

      // Explanation
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('WHAT IS MONTE CARLO SIMULATION?',
              style: TextStyle(color: AppTheme.muted, fontSize: 9, letterSpacing: 2)),
          SizedBox(height: 8),
          Text(
            'Monte Carlo simulation runs your historical trades in 1,000 different random '
            'orderings. Since the future sequence of wins/losses is unknown, this shows the '
            'statistical range of possible outcomes:\n\n'
            '• P5 = worst 5% scenario (your downside risk)\n'
            '• Median = most likely outcome\n'
            '• P95 = best 5% scenario (your upside)\n'
            '• Prob. of Profit = % of simulations that end profitable',
            style: TextStyle(color: AppTheme.text, fontSize: 11, height: 1.5),
          ),
        ]),
      ),
    ]);
  }

  Widget _buildMonteCarloChart(MonteCarlo mc) {
    if (mc.samplePaths.isEmpty) return const SizedBox();
    // Use up to 5 paths for display
    final paths = mc.samplePaths.take(5).toList();
    final maxLen = paths.map((p) => p.length).reduce((a, b) => a > b ? a : b);
    if (maxLen == 0) return const SizedBox();

    // Build line chart data
    final List<LineChartBarData> lines = [];
    final colors = [AppTheme.green, AppTheme.blue, AppTheme.gold, AppTheme.red, AppTheme.muted];
    for (int i = 0; i < paths.length; i++) {
      final path = paths[i];
      final spots = path.asMap().entries
          .map((e) => FlSpot(e.key.toDouble(), e.value))
          .toList();
      lines.add(LineChartBarData(
        spots: spots,
        isCurved: true, curveSmoothness: 0.2,
        color: colors[i % colors.length].withOpacity(0.8),
        barWidth: 1.5, dotData: const FlDotData(show: false),
        belowBarData: BarAreaData(show: false),
      ));
    }

    // Y-axis range
    final allVals = paths.expand((p) => p);
    final minY = allVals.fold<double>(double.infinity, (a, b) => a < b ? a : b);
    final maxY = allVals.fold<double>(double.negativeInfinity, (a, b) => a > b ? a : b);
    final pad = (maxY - minY) * 0.1;

    return LineChart(LineChartData(
      lineBarsData: lines,
      minY: minY - pad, maxY: maxY + pad,
      gridData: FlGridData(
        show: true,
        getDrawingHorizontalLine: (_) => FlLine(color: AppTheme.border, strokeWidth: 0.5),
        getDrawingVerticalLine: (_) => FlLine(color: AppTheme.border.withOpacity(0.3), strokeWidth: 0.5),
      ),
      borderData: FlBorderData(
        show: true, border: Border.all(color: AppTheme.border, width: 0.5)),
      titlesData: FlTitlesData(
        leftTitles: AxisTitles(sideTitles: SideTitles(
          showTitles: true, reservedSize: 52,
          getTitlesWidget: (v, _) => Text(
            '₹${(v / 1000).toStringAsFixed(0)}K',
            style: const TextStyle(color: AppTheme.muted, fontSize: 8),
          ),
        )),
        bottomTitles: AxisTitles(sideTitles: SideTitles(
          showTitles: true, reservedSize: 18,
          getTitlesWidget: (v, _) => Text('${v.toInt()}', style: const TextStyle(color: AppTheme.muted, fontSize: 8)),
        )),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      extraLinesData: ExtraLinesData(horizontalLines: [
        HorizontalLine(y: 0, color: AppTheme.border, strokeWidth: 1,
            dashArray: [4, 4],
            label: HorizontalLineLabel(show: true, labelResolver: (_) => '0',
                style: const TextStyle(color: AppTheme.muted, fontSize: 8))),
      ]),
    ));
  }

  Widget _legend(Color color, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 16, height: 2, color: color),
    const SizedBox(width: 4),
    Text(label, style: const TextStyle(color: AppTheme.muted, fontSize: 9)),
  ]);

  // ────────────────────── TAB 3: WALK-FORWARD ──────────────────────────────
  Widget _buildWalkForward() {
    final wf = _data!.wf;
    final effColor = wf.avgEfficiency >= 60 ? AppTheme.green :
                     wf.avgEfficiency >= 40 ? AppTheme.gold : AppTheme.red;

    return ListView(padding: const EdgeInsets.all(12), children: [
      // Verdict banner
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: effColor.withOpacity(0.08),
          border: Border.all(color: effColor, width: 1.5),
        ),
        child: Row(children: [
          Icon(wf.avgEfficiency >= 60 ? Icons.verified : Icons.warning_amber,
              color: effColor, size: 24),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('AVG EFFICIENCY: ${wf.avgEfficiency.toStringAsFixed(1)}%',
              style: TextStyle(color: effColor, fontSize: 13, fontWeight: FontWeight.w800, fontFamily: 'monospace')),
            Text(wf.verdict.isNotEmpty ? wf.verdict : 'Walk-forward analysis complete',
              style: const TextStyle(color: AppTheme.muted, fontSize: 10, height: 1.4)),
          ])),
        ]),
      ),
      const SizedBox(height: 12),

      const SectionHeader(title: 'Walk-Forward Windows'),
      const SizedBox(height: 8),

      if (wf.windows.isEmpty)
        const Center(child: Text('No walk-forward data', style: TextStyle(color: AppTheme.muted)))
      else
        ...wf.windows.map(_buildWindowCard),

      const SizedBox(height: 14),
      // Bar chart
      if (wf.windows.isNotEmpty) ...[
        const SectionHeader(title: 'Efficiency by Window'),
        const SizedBox(height: 8),
        Container(
          height: 180,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
          child: _buildWFChart(wf),
        ),
        const SizedBox(height: 14),
      ],

      // Explanation
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('WHAT IS WALK-FORWARD ANALYSIS?',
              style: TextStyle(color: AppTheme.muted, fontSize: 9, letterSpacing: 2)),
          SizedBox(height: 8),
          Text(
            'Walk-forward testing divides the data into 4 time windows. Each window trains the '
            'strategy parameters on historical data (in-sample) then tests it on new unseen data '
            '(out-of-sample). This reveals whether the strategy genuinely works or just overfits.\n\n'
            '• Efficiency ≥ 60% = strategy generalises well (robust)\n'
            '• Efficiency 40-60% = moderate — monitor live performance\n'
            '• Efficiency < 40% = possible overfitting — trade cautiously\n\n'
            'Efficiency = (Out-of-sample P&L / In-sample P&L) × 100',
            style: TextStyle(color: AppTheme.text, fontSize: 11, height: 1.5),
          ),
        ]),
      ),
    ]);
  }

  Widget _buildWindowCard(WalkForwardWindow w) {
    final effColor = w.efficiency >= 60 ? AppTheme.green : w.efficiency >= 40 ? AppTheme.gold : AppTheme.red;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(w.label, style: const TextStyle(color: AppTheme.text, fontSize: 11, fontWeight: FontWeight.w700)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            color: effColor.withOpacity(0.15),
            child: Text('${w.efficiency.toStringAsFixed(0)}% efficiency',
              style: TextStyle(color: effColor, fontSize: 10, fontWeight: FontWeight.w800)),
          ),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _wfBox('Train Trades', '${w.trainTrades}',
              'Win: ${w.trainWinRate.toStringAsFixed(0)}% · P&L: ₹${(w.trainPnl / 1000).toStringAsFixed(1)}K',
              AppTheme.blue)),
          const SizedBox(width: 6),
          Expanded(child: _wfBox('Test Trades', '${w.testTrades}',
              'Win: ${w.testWinRate.toStringAsFixed(0)}% · P&L: ₹${(w.testPnl / 1000).toStringAsFixed(1)}K',
              effColor)),
        ]),
      ]),
    );
  }

  Widget _wfBox(String label, String value, String sub, Color color) => Container(
    padding: const EdgeInsets.all(8),
    color: AppTheme.bg,
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: AppTheme.muted, fontSize: 9, letterSpacing: 1)),
      Text(value, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w800, fontFamily: 'monospace')),
      Text(sub, style: const TextStyle(color: AppTheme.muted, fontSize: 9)),
    ]),
  );

  Widget _buildWFChart(WalkForward wf) {
    final bars = wf.windows.asMap().entries.map((e) {
      final w = e.value;
      final color = w.efficiency >= 60 ? AppTheme.green :
                    w.efficiency >= 40 ? AppTheme.gold : AppTheme.red;
      return BarChartGroupData(x: e.key, barRods: [
        BarChartRodData(
          toY: w.efficiency.clamp(0, 100),
          color: color, width: 30, borderRadius: BorderRadius.zero,
        ),
      ]);
    }).toList();

    return BarChart(BarChartData(
      barGroups: bars,
      maxY: 100, minY: 0,
      gridData: FlGridData(
        show: true,
        getDrawingHorizontalLine: (_) => FlLine(color: AppTheme.border, strokeWidth: 0.5),
        drawVerticalLine: false,
      ),
      borderData: FlBorderData(show: true, border: Border.all(color: AppTheme.border, width: 0.5)),
      titlesData: FlTitlesData(
        leftTitles: AxisTitles(sideTitles: SideTitles(
          showTitles: true, reservedSize: 36,
          getTitlesWidget: (v, _) => Text('${v.toInt()}%', style: const TextStyle(color: AppTheme.muted, fontSize: 8)),
        )),
        bottomTitles: AxisTitles(sideTitles: SideTitles(
          showTitles: true, reservedSize: 28,
          getTitlesWidget: (v, m) {
            final i = v.toInt();
            if (i < 0 || i >= wf.windows.length) return const SizedBox();
            final lbl = wf.windows[i].label.split(' ').first;
            return Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(lbl, style: const TextStyle(color: AppTheme.muted, fontSize: 8)),
            );
          },
        )),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      extraLinesData: ExtraLinesData(horizontalLines: [
        HorizontalLine(y: 60, color: AppTheme.green.withOpacity(0.5),
            strokeWidth: 1, dashArray: [4, 4]),
      ]),
    ));
  }
}

class _MRow extends StatelessWidget {
  final String k, v;
  const _MRow(this.k, this.v);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 120, child: Text(k, style: const TextStyle(color: AppTheme.muted, fontSize: 10))),
      Expanded(child: Text(v, style: const TextStyle(color: AppTheme.text, fontSize: 10, fontWeight: FontWeight.w600))),
    ]),
  );
}
