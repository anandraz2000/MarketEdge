class PaperTrade {
  final String id;
  final String date;
  final String optionType;
  final double entryNifty;
  final double entryPremium;
  final double? exitNifty;
  final double? exitPremium;
  final int lots;
  final double? pnl;
  final String status;
  final String regime;
  final String? exitReason;

  PaperTrade({
    required this.id, required this.date, required this.optionType,
    required this.entryNifty, required this.entryPremium,
    this.exitNifty, this.exitPremium, required this.lots,
    this.pnl, required this.status, required this.regime, this.exitReason,
  });

  factory PaperTrade.fromJson(Map<String, dynamic> j) => PaperTrade(
    id: j['id'] ?? '',
    date: j['date'] ?? '',
    optionType: j['option_type'] ?? 'CE',
    entryNifty: (j['entry_nifty'] ?? 0).toDouble(),
    entryPremium: (j['entry_premium'] ?? 0).toDouble(),
    exitNifty: j['exit_nifty']?.toDouble(),
    exitPremium: j['exit_premium']?.toDouble(),
    lots: j['lots'] ?? 3,
    pnl: j['pnl']?.toDouble(),
    status: j['status'] ?? 'OPEN',
    regime: j['regime'] ?? 'BULL',
    exitReason: j['exit_reason'],
  );

  bool get isWin => (pnl ?? 0) > 0;
}

class PaperTradeStatus {
  final PaperTrade? openTrade;
  final List<PaperTrade> closedTrades;
  final double totalPnl;
  final int totalTrades;
  final int wins;
  final int losses;
  final double winRate;
  final double currentNifty;
  final double unrealizedPnl;
  final String dataSource;

  PaperTradeStatus({
    this.openTrade, required this.closedTrades, required this.totalPnl,
    required this.totalTrades, required this.wins, required this.losses,
    required this.winRate, required this.currentNifty,
    required this.unrealizedPnl, required this.dataSource,
  });

  factory PaperTradeStatus.fromJson(Map<String, dynamic> j) => PaperTradeStatus(
    openTrade: j['open_trade'] != null ? PaperTrade.fromJson(j['open_trade']) : null,
    closedTrades: (j['closed_trades'] as List? ?? []).map((t) => PaperTrade.fromJson(t)).toList(),
    totalPnl: (j['total_pnl'] ?? 0).toDouble(),
    totalTrades: j['total_trades'] ?? 0,
    wins: j['wins'] ?? 0,
    losses: j['losses'] ?? 0,
    winRate: (j['win_rate'] ?? 0).toDouble(),
    currentNifty: (j['current_nifty'] ?? 0).toDouble(),
    unrealizedPnl: (j['unrealized_pnl'] ?? 0).toDouble(),
    dataSource: j['data_source'] ?? 'Upstox Historical',
  );
}
