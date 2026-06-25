class BacktestStats {
  final int totalTrades;
  final double winRate;
  final double totalPnl;
  final double cagr;
  final double sharpe;
  final double maxDrawdown;
  final double profitFactor;
  final double avgProfit;
  final double avgLoss;

  BacktestStats({
    required this.totalTrades, required this.winRate, required this.totalPnl,
    required this.cagr, required this.sharpe, required this.maxDrawdown,
    required this.profitFactor, required this.avgProfit, required this.avgLoss,
  });

  factory BacktestStats.fromJson(Map<String, dynamic> j) => BacktestStats(
    totalTrades: j['total_trades'] ?? 0,
    winRate: (j['win_rate'] ?? 0).toDouble(),
    totalPnl: (j['total_pnl'] ?? 0).toDouble(),
    cagr: (j['cagr'] ?? 0).toDouble(),
    sharpe: (j['sharpe'] ?? 0).toDouble(),
    maxDrawdown: (j['max_drawdown'] ?? 0).toDouble(),
    profitFactor: (j['profit_factor'] ?? 0).toDouble(),
    avgProfit: (j['avg_profit'] ?? 0).toDouble(),
    avgLoss: (j['avg_loss'] ?? 0).toDouble(),
  );
}

class MonteCarlo {
  final int simulations;
  final double medianFinalPnl;
  final double p5FinalPnl;
  final double p95FinalPnl;
  final double probProfit;
  final double expectedCagr;
  final List<List<double>> samplePaths;

  MonteCarlo({
    required this.simulations, required this.medianFinalPnl,
    required this.p5FinalPnl, required this.p95FinalPnl,
    required this.probProfit, required this.expectedCagr,
    required this.samplePaths,
  });

  factory MonteCarlo.fromJson(Map<String, dynamic> j) => MonteCarlo(
    simulations: j['simulations'] ?? 1000,
    medianFinalPnl: (j['median_final_pnl'] ?? 0).toDouble(),
    p5FinalPnl: (j['p5_final_pnl'] ?? 0).toDouble(),
    p95FinalPnl: (j['p95_final_pnl'] ?? 0).toDouble(),
    probProfit: (j['prob_profit'] ?? 0).toDouble(),
    expectedCagr: (j['expected_cagr'] ?? 0).toDouble(),
    samplePaths: (j['sample_paths'] as List? ?? [])
        .map((p) => (p as List).map((v) => (v as num).toDouble()).toList())
        .toList(),
  );
}

class WalkForwardWindow {
  final String label;
  final int trainTrades;
  final double trainWinRate;
  final double trainPnl;
  final int testTrades;
  final double testWinRate;
  final double testPnl;
  final double efficiency;

  WalkForwardWindow({
    required this.label, required this.trainTrades, required this.trainWinRate,
    required this.trainPnl, required this.testTrades, required this.testWinRate,
    required this.testPnl, required this.efficiency,
  });

  factory WalkForwardWindow.fromJson(Map<String, dynamic> j) => WalkForwardWindow(
    label: j['label'] ?? '',
    trainTrades: j['train_trades'] ?? 0,
    trainWinRate: (j['train_win_rate'] ?? 0).toDouble(),
    trainPnl: (j['train_pnl'] ?? 0).toDouble(),
    testTrades: j['test_trades'] ?? 0,
    testWinRate: (j['test_win_rate'] ?? 0).toDouble(),
    testPnl: (j['test_pnl'] ?? 0).toDouble(),
    efficiency: (j['efficiency'] ?? 0).toDouble(),
  );
}

class WalkForward {
  final List<WalkForwardWindow> windows;
  final double avgEfficiency;
  final String verdict;

  WalkForward({required this.windows, required this.avgEfficiency, required this.verdict});

  factory WalkForward.fromJson(Map<String, dynamic> j) => WalkForward(
    windows: (j['windows'] as List? ?? []).map((w) => WalkForwardWindow.fromJson(w)).toList(),
    avgEfficiency: (j['avg_efficiency'] ?? 0).toDouble(),
    verdict: j['verdict'] ?? '',
  );
}

class BacktestSummary {
  final BacktestStats stats;
  final MonteCarlo mc;
  final WalkForward wf;
  final String dataSource;

  BacktestSummary({required this.stats, required this.mc, required this.wf, required this.dataSource});

  factory BacktestSummary.fromJson(Map<String, dynamic> j) => BacktestSummary(
    stats: BacktestStats.fromJson(j['stats'] ?? {}),
    mc: MonteCarlo.fromJson(j['mc'] ?? {}),
    wf: WalkForward.fromJson(j['wf'] ?? {}),
    dataSource: (j['result'] as Map?)?['data_source'] ?? 'Upstox Historical',
  );
}

class Plan {
  final String id, name, emoji, capitalLabel, description, color;
  final int capital, lots, pricePerMonth;
  final int? realMonthly, freeTrialDays, profitSharePct;
  final double? cagr;

  Plan({
    required this.id, required this.name, required this.emoji, required this.capital,
    required this.capitalLabel, required this.lots, required this.pricePerMonth,
    required this.description, required this.color,
    this.realMonthly, this.freeTrialDays, this.profitSharePct, this.cagr,
  });

  factory Plan.fromJson(Map<String, dynamic> j) => Plan(
    id: j['id'] ?? '', name: j['name'] ?? '', emoji: j['emoji'] ?? '',
    capital: j['capital'] ?? 0, capitalLabel: j['capital_label'] ?? '',
    lots: j['lots'] ?? 1, pricePerMonth: j['price_per_month'] ?? 0,
    description: j['description'] ?? '', color: j['color'] ?? '#8B949E',
    realMonthly: j['real_monthly'], freeTrialDays: j['free_trial_days'],
    profitSharePct: j['profit_share_pct'], cagr: j['cagr']?.toDouble(),
  );
}
