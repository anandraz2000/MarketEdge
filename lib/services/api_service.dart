import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/signal.dart';
import '../models/paper_trade.dart';
import '../models/backtest.dart';

class ApiService {
  // ── SET YOUR DEPLOYED NIFTYEDGE API URL HERE ──────────────────────────────
  static const String baseUrl = 'https://YOUR_REPLIT_DOMAIN/api';
  // Example: 'https://niftyedge.yourname.repl.co/api'
  // ─────────────────────────────────────────────────────────────────────────

  static const Duration _timeout = Duration(seconds: 20);

  static Future<Map<String, dynamic>> _get(String path) async {
    final res = await http.get(
      Uri.parse('$baseUrl$path'),
      headers: {'Accept': 'application/json'},
    ).timeout(_timeout);
    if (res.statusCode == 200) return jsonDecode(res.body) as Map<String, dynamic>;
    throw Exception('HTTP ${res.statusCode} on $path');
  }

  static Future<void> _post(String path) async {
    await http.post(Uri.parse('$baseUrl$path')).timeout(_timeout);
  }

  // Signals
  static Future<LiveSignal> getLiveSignal() async =>
      LiveSignal.fromJson(await _get('/signals/latest'));

  static Future<List<SignalHistoryItem>> getSignalHistory({int limit = 30}) async {
    final d = await _get('/signals/history?limit=$limit');
    return (d['signals'] as List).map((s) => SignalHistoryItem.fromJson(s)).toList();
  }

  static Future<Performance> getPerformance() async =>
      Performance.fromJson(await _get('/signals/performance'));

  // Paper Trade
  static Future<PaperTradeStatus> getPaperTradeStatus() async =>
      PaperTradeStatus.fromJson(await _get('/paper-trade/status'));

  static Future<void> resetPaperTrades() async => _post('/paper-trade/reset');

  // Backtest (Monte Carlo + Walk-Forward)
  static Future<BacktestSummary> getBacktestSummary() async =>
      BacktestSummary.fromJson(await _get('/backtest/summary'));

  // Plans
  static Future<List<Plan>> getPlans() async {
    final d = await _get('/plans');
    return (d['plans'] as List).map((p) => Plan.fromJson(p)).toList();
  }
}
