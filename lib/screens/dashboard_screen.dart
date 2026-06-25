import 'dart:async';
import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/trading_models.dart';
import '../services/market_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Signal?     _signal;
  MarketData? _market;
  Map<String,dynamic>? _autoConfig;
  bool _loading = true;
  String? _error;
  Timer? _timer;

  @override
  void initState() { super.initState(); _load(); _timer = Timer.periodic(const Duration(seconds: 30), (_) => _load()); }
  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        MarketService.getLatestSignal(),
        MarketService.getMarket(),
        MarketService.getAutoConfig(),
      ]);
      if (mounted) setState(() {
        _signal     = results[0] as Signal?;
        _market     = results[1] as MarketData?;
        _autoConfig = results[2] as Map<String,dynamic>?;
        _loading    = false; _error = null;
      });
    } catch (e) {
      if (mounted) setState(() { _loading = false; _error = e.toString(); });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.bg,
    appBar: AppBar(title: const Text('DASHBOARD'),
      actions: [IconButton(icon: const Icon(Icons.refresh, size: 18), onPressed: _load)]),
    body: _loading
      ? const Center(child: CircularProgressIndicator(color: AppTheme.blue))
      : RefreshIndicator(onRefresh: _load, child: ListView(
          padding: const EdgeInsets.all(14), children: [
          if (_error != null) Container(
            padding: const EdgeInsets.all(10), margin: const EdgeInsets.only(bottom: 12),
            color: AppTheme.red.withOpacity(0.1),
            child: Text(_error!, style: const TextStyle(color: AppTheme.red, fontSize: 11))),

          // Market overview
          if (_market != null) ...[
            _lbl('MARKET OVERVIEW'), const SizedBox(height: 8),
            Container(padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
              child: Column(children: [
                Row(children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('NIFTY 50', style: TextStyle(color: AppTheme.muted, fontSize: 9, letterSpacing: 2)),
                    Text('₹${_market!.niftyLtp.toStringAsFixed(2)}',
                      style: const TextStyle(color: AppTheme.text, fontSize: 26, fontWeight: FontWeight.w900, fontFamily: 'monospace')),
                  ]),
                  const Spacer(),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('${_market!.niftyChange >= 0 ? "+" : ""}${_market!.niftyChange.toStringAsFixed(2)}',
                      style: TextStyle(
                        color: _market!.niftyChange >= 0 ? AppTheme.green : AppTheme.red,
                        fontSize: 14, fontWeight: FontWeight.w800)),
                    Text('${_market!.niftyChange >= 0 ? "+" : ""}${_market!.niftyChangePct.toStringAsFixed(2)}%',
                      style: TextStyle(color: _market!.niftyChange >= 0 ? AppTheme.green : AppTheme.red, fontSize: 11)),
                  ]),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: _mStat('TREND', _market!.trend,
                    _market!.trend == 'UP' ? AppTheme.green : _market!.trend == 'DOWN' ? AppTheme.red : AppTheme.muted)),
                  const SizedBox(width: 8),
                  Expanded(child: _mStat('SENTIMENT', _market!.sentiment,
                    _market!.sentiment == 'BULLISH' ? AppTheme.green : _market!.sentiment == 'BEARISH' ? AppTheme.red : AppTheme.muted)),
                  if (_market!.vix != null) ...[const SizedBox(width: 8),
                    Expanded(child: _mStat('VIX', _market!.vix!.toStringAsFixed(2), AppTheme.purple))],
                ]),
              ])),
            const SizedBox(height: 16),
          ],

          // Auto config
          if (_autoConfig != null) ...[
            _lbl('AUTO-TRADER SETUP'), const SizedBox(height: 8),
            Container(padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
              child: Column(children: [
                _cfgRow('Nifty LTP', '₹${(_autoConfig!['nifty_ltp'] as num?)?.toStringAsFixed(2) ?? "—"}'),
                _cfgRow('ATM Strike', '${_autoConfig!['atm'] ?? "—"}'),
                _cfgRow('CE Strike', '${_autoConfig!['ce_strike'] ?? "—"} (ATM+100)'),
                _cfgRow('PE Strike', '${_autoConfig!['pe_strike'] ?? "—"} (ATM-100)'),
                _cfgRow('Expiry', '${_autoConfig!['expiry'] ?? "—"}'),
              ])),
            const SizedBox(height: 16),
          ],

          // Latest signal
          _lbl('LATEST SIGNAL'), const SizedBox(height: 8),
          if (_signal == null) Container(
            padding: const EdgeInsets.all(20), alignment: Alignment.center,
            decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
            child: const Text('No signal available', style: TextStyle(color: AppTheme.muted, fontSize: 12)))
          else _signalCard(_signal!),

          const SizedBox(height: 30),
        ])));

  Widget _signalCard(Signal s) {
    final col = s.action == 'BUY CE' ? AppTheme.green : s.action == 'BUY PE' ? AppTheme.red : AppTheme.muted;
    return Container(padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: col.withOpacity(0.06), border: Border.all(color: col.withOpacity(0.6))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            color: col.withOpacity(0.2),
            child: Text(s.action, style: TextStyle(color: col, fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1))),
          const Spacer(),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${(s.confidence * 100).toStringAsFixed(0)}% confidence',
              style: TextStyle(color: col, fontSize: 11, fontWeight: FontWeight.w700)),
            Text(s.symbol, style: const TextStyle(color: AppTheme.muted, fontSize: 9)),
          ]),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _sigStat('Strike', '${s.strike} ${s.optionType}', AppTheme.text)),
          Expanded(child: _sigStat('Expiry', s.expiry, AppTheme.text)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _sigStat('Entry', '₹${s.entryPrice.toStringAsFixed(2)}', AppTheme.blue)),
          Expanded(child: _sigStat('Target', '₹${s.targetPrice.toStringAsFixed(2)}', AppTheme.green)),
          Expanded(child: _sigStat('Stop Loss', '₹${s.stopLoss.toStringAsFixed(2)}', AppTheme.red)),
        ]),
        if (s.reason.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(s.reason, style: const TextStyle(color: AppTheme.muted, fontSize: 10, height: 1.4)),
        ],
        const SizedBox(height: 8),
        Text(s.timestamp, style: const TextStyle(color: AppTheme.muted, fontSize: 9)),
      ]));
  }

  Widget _mStat(String lbl, String val, Color col) => Column(children: [
    Text(lbl, style: const TextStyle(color: AppTheme.muted, fontSize: 8, letterSpacing: 1)),
    const SizedBox(height: 4),
    Text(val, style: TextStyle(color: col, fontSize: 11, fontWeight: FontWeight.w800)),
  ]);

  Widget _sigStat(String lbl, String val, Color col) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(lbl, style: const TextStyle(color: AppTheme.muted, fontSize: 8, letterSpacing: 1)),
    Text(val, style: TextStyle(color: col, fontSize: 11, fontWeight: FontWeight.w700, fontFamily: 'monospace')),
  ]);

  Widget _cfgRow(String k, String v) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(children: [
      SizedBox(width: 110, child: Text(k, style: const TextStyle(color: AppTheme.muted, fontSize: 11))),
      Text(v, style: const TextStyle(color: AppTheme.text, fontSize: 11, fontWeight: FontWeight.w700, fontFamily: 'monospace')),
    ]));

  Widget _lbl(String t) => Text(t, style: const TextStyle(color: AppTheme.muted, fontSize: 9, letterSpacing: 2, fontWeight: FontWeight.w700));
}
