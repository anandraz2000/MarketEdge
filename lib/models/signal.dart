class LiveSignal {
  final String signal;
  final String optionType;
  final String regime;
  final String vixRegime;
  final double price;
  final double indiaVix;
  final double rsi;
  final double macd;
  final double macdSignal;
  final int supertrend;
  final double ema9;
  final double ema21;
  final double sma50;
  final int bullScore;
  final int bearScore;
  final String rationale;
  final String vixWarning;
  final String timestamp;
  final int lotSize;
  final double optionPremium;
  final double atmStrike;
  final double recommendedCeStrike;
  final double recommendedPeStrike;
  final String dataSource;

  LiveSignal({
    required this.signal, required this.optionType, required this.regime,
    required this.vixRegime, required this.price, required this.indiaVix,
    required this.rsi, required this.macd, required this.macdSignal,
    required this.supertrend, required this.ema9, required this.ema21,
    required this.sma50, required this.bullScore, required this.bearScore,
    required this.rationale, required this.vixWarning, required this.timestamp,
    required this.lotSize, required this.optionPremium, required this.atmStrike,
    required this.recommendedCeStrike, required this.recommendedPeStrike,
    required this.dataSource,
  });

  factory LiveSignal.fromJson(Map<String, dynamic> j) => LiveSignal(
    signal: j['signal'] ?? 'HOLD',
    optionType: j['option_type'] ?? 'NONE',
    regime: j['regime'] ?? 'CHOPPY',
    vixRegime: j['vix_regime'] ?? 'NORMAL',
    price: (j['price'] ?? 0).toDouble(),
    indiaVix: (j['india_vix'] ?? 14.5).toDouble(),
    rsi: (j['rsi'] ?? 50).toDouble(),
    macd: (j['macd'] ?? 0).toDouble(),
    macdSignal: (j['macd_signal'] ?? 0).toDouble(),
    supertrend: j['supertrend'] ?? 0,
    ema9: (j['ema9'] ?? 0).toDouble(),
    ema21: (j['ema21'] ?? 0).toDouble(),
    sma50: (j['sma50'] ?? 0).toDouble(),
    bullScore: j['bull_score'] ?? 0,
    bearScore: j['bear_score'] ?? 0,
    rationale: j['rationale'] ?? '',
    vixWarning: j['vix_warning'] ?? '',
    timestamp: j['timestamp'] ?? '',
    lotSize: j['lot_size'] ?? 50,
    optionPremium: (j['option_premium'] ?? 0).toDouble(),
    atmStrike: (j['atm_strike'] ?? 0).toDouble(),
    recommendedCeStrike: (j['recommended_ce_strike'] ?? 0).toDouble(),
    recommendedPeStrike: (j['recommended_pe_strike'] ?? 0).toDouble(),
    dataSource: j['data_source'] ?? 'Simulated',
  );

  String get displaySignal {
    if (signal == 'BUY' && optionType == 'CE') return 'BUY CE';
    if (signal == 'BUY' && optionType == 'PE') return 'BUY PE';
    return 'HOLD';
  }

  bool get isBull => signal == 'BUY' && optionType == 'CE';
  bool get isBear => signal == 'BUY' && optionType == 'PE';
  bool get isHold => signal == 'HOLD';
}

class SignalHistoryItem {
  final String id;
  final String date;
  final String signal;
  final String optionType;
  final String regime;
  final double price;
  final double entryPremium;
  final double exitPremium;
  final double pnl;
  final double confidence;
  final String dayOfWeek;

  SignalHistoryItem({
    required this.id, required this.date, required this.signal,
    required this.optionType, required this.regime, required this.price,
    required this.entryPremium, required this.exitPremium,
    required this.pnl, required this.confidence, required this.dayOfWeek,
  });

  factory SignalHistoryItem.fromJson(Map<String, dynamic> j) => SignalHistoryItem(
    id: j['id'] ?? '',
    date: j['date'] ?? '',
    signal: j['signal'] ?? 'HOLD',
    optionType: j['option_type'] ?? 'NONE',
    regime: j['regime'] ?? 'CHOPPY',
    price: (j['price'] ?? 0).toDouble(),
    entryPremium: (j['entry_premium'] ?? 0).toDouble(),
    exitPremium: (j['exit_premium'] ?? 0).toDouble(),
    pnl: (j['pnl'] ?? 0).toDouble(),
    confidence: (j['confidence'] ?? 0.5).toDouble(),
    dayOfWeek: j['day_of_week'] ?? '',
  );
}

class Performance {
  final int totalTrades;
  final double winRate;
  final double totalPnl;
  final double cagr;
  final double sharpe;
  final double maxDrawdown;
  final double profitFactor;
  final double avgProfit;
  final double avgLoss;
  final String lastUpdated;

  Performance({
    required this.totalTrades, required this.winRate, required this.totalPnl,
    required this.cagr, required this.sharpe, required this.maxDrawdown,
    required this.profitFactor, required this.avgProfit, required this.avgLoss,
    required this.lastUpdated,
  });

  factory Performance.fromJson(Map<String, dynamic> j) => Performance(
    totalTrades: j['total_trades'] ?? 0,
    winRate: (j['win_rate'] ?? 0).toDouble(),
    totalPnl: (j['total_pnl'] ?? 0).toDouble(),
    cagr: (j['cagr'] ?? 0).toDouble(),
    sharpe: (j['sharpe'] ?? 0).toDouble(),
    maxDrawdown: (j['max_drawdown'] ?? 0).toDouble(),
    profitFactor: (j['profit_factor'] ?? 0).toDouble(),
    avgProfit: (j['avg_profit'] ?? 0).toDouble(),
    avgLoss: (j['avg_loss'] ?? 0).toDouble(),
    lastUpdated: j['last_updated'] ?? '',
  );
}
