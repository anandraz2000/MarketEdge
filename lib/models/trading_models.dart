class TradePosition {
  final String side;       // 'CE' or 'PE'
  final int    lots;
  final double entryPrice;
  final String orderId;
  final String entryTime;

  const TradePosition({
    required this.side, required this.lots,
    required this.entryPrice, required this.orderId, required this.entryTime,
  });

  factory TradePosition.fromJson(Map<String,dynamic> j) => TradePosition(
    side: j['side'] ?? '', lots: j['lots'] ?? 0,
    entryPrice: (j['entry_price'] as num?)?.toDouble() ?? 0.0,
    orderId: j['order_id'] ?? '', entryTime: j['entry_time'] ?? '',
  );
}

class AutoTraderLogEntry {
  final String time, level, msg;
  const AutoTraderLogEntry({required this.time, required this.level, required this.msg});
  factory AutoTraderLogEntry.fromJson(Map<String,dynamic> j) =>
    AutoTraderLogEntry(time: j['time']??'', level: j['level']??'INFO', msg: j['msg']??'');
}

class AutoTraderStatus {
  final bool   running, authenticated, marketHours;
  final double todayPnl;
  final int    tradesToday;
  final String? lastSignal, lastPoll;
  final TradePosition? currentPosition;
  final Map<String,dynamic> config;
  final List<AutoTraderLogEntry> log;

  const AutoTraderStatus({
    required this.running, required this.authenticated, required this.marketHours,
    required this.todayPnl, required this.tradesToday,
    this.lastSignal, this.lastPoll, this.currentPosition,
    required this.config, required this.log,
  });

  factory AutoTraderStatus.fromJson(Map<String,dynamic> j) => AutoTraderStatus(
    running:        j['running'] == true,
    authenticated:  j['auth_status'] == true || j['authenticated'] == true,
    marketHours:    j['market_hours'] == true,
    todayPnl:       (j['today_pnl'] as num?)?.toDouble() ?? 0.0,
    tradesToday:    j['trades_today'] as int? ?? 0,
    lastSignal:     j['last_signal'] as String?,
    lastPoll:       j['last_poll'] as String?,
    currentPosition: j['current_position'] != null
        ? TradePosition.fromJson(j['current_position'] as Map<String,dynamic>) : null,
    config:         (j['config'] as Map<String,dynamic>?) ?? {},
    log:            ((j['log'] as List?)?.cast<Map<String,dynamic>>() ?? [])
                        .map(AutoTraderLogEntry.fromJson).toList().reversed.toList(),
  );
}

class Signal {
  final String symbol, action, expiry, strike, optionType, reason;
  final double confidence, entryPrice, targetPrice, stopLoss;
  final String timestamp;

  const Signal({
    required this.symbol, required this.action, required this.expiry,
    required this.strike, required this.optionType, required this.reason,
    required this.confidence, required this.entryPrice,
    required this.targetPrice, required this.stopLoss, required this.timestamp,
  });

  factory Signal.fromJson(Map<String,dynamic> j) => Signal(
    symbol:      j['symbol']      ?? 'NIFTY',
    action:      j['action']      ?? 'WAIT',
    expiry:      j['expiry']      ?? '',
    strike:      j['strike']?.toString() ?? '',
    optionType:  j['optionType']  ?? j['option_type'] ?? '',
    reason:      j['reason']      ?? '',
    confidence:  (j['confidence'] as num?)?.toDouble() ?? 0.0,
    entryPrice:  (j['entryPrice'] as num?)?.toDouble() ?? 0.0,
    targetPrice: (j['targetPrice'] as num?)?.toDouble() ?? 0.0,
    stopLoss:    (j['stopLoss'] as num?)?.toDouble() ?? 0.0,
    timestamp:   j['timestamp'] ?? '',
  );
}

class MarketData {
  final double niftyLtp, niftyChange, niftyChangePct;
  final String trend, sentiment;
  final double? vix;

  const MarketData({
    required this.niftyLtp, required this.niftyChange,
    required this.niftyChangePct, required this.trend,
    required this.sentiment, this.vix,
  });

  factory MarketData.fromJson(Map<String,dynamic> j) => MarketData(
    niftyLtp:       (j['nifty_ltp'] as num?)?.toDouble() ?? 0.0,
    niftyChange:    (j['nifty_change'] as num?)?.toDouble() ?? 0.0,
    niftyChangePct: (j['nifty_change_pct'] as num?)?.toDouble() ?? 0.0,
    trend:          j['trend'] ?? 'NEUTRAL',
    sentiment:      j['sentiment'] ?? 'NEUTRAL',
    vix:            (j['vix'] as num?)?.toDouble(),
  );
}

class OrderResult {
  final bool   success;
  final String orderId, message;
  const OrderResult({required this.success, required this.orderId, required this.message});
  factory OrderResult.fromJson(Map<String,dynamic> j) => OrderResult(
    success: j['success'] == true,
    orderId: j['order_id'] ?? '',
    message: j['message'] ?? '',
  );
}
