import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/trading_models.dart';

class AutoTraderService {
  static const _h = {'Content-Type': 'application/json'};
  static const _timeout = Duration(seconds: 20);

  static Future<bool> isAuthenticated() async {
    try {
      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/trading/auth/status'), headers: _h).timeout(_timeout);
      if (res.statusCode == 200) {
        return (jsonDecode(res.body) as Map<String,dynamic>)['authenticated'] == true;
      }
    } catch (_) {}
    return false;
  }

  static Future<AutoTraderStatus> getStatus() async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/autotrader/status'), headers: _h).timeout(_timeout);
    if (res.statusCode != 200) throw Exception('Status ${res.statusCode}');
    return AutoTraderStatus.fromJson(jsonDecode(res.body) as Map<String,dynamic>);
  }

  /// Smart-start: server auto-picks strikes from live Nifty LTP
  static Future<Map<String,dynamic>> smartStart({
    int lots = 3, double stopLossPct = 40.0, double maxDailyLoss = 15000, String product = 'D',
  }) async {
    final res = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/autotrader/smart-start'),
      headers: _h,
      body: jsonEncode({
        'lots': lots, 'stop_loss_pct': stopLossPct,
        'max_daily_loss': maxDailyLoss, 'product': product,
      }),
    ).timeout(const Duration(seconds: 30));
    if (res.statusCode != 200) throw Exception('Smart-start failed: ${res.body}');
    return jsonDecode(res.body) as Map<String,dynamic>;
  }

  static Future<void> stop({bool exitPosition = true}) async {
    final res = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/autotrader/stop'),
      headers: _h,
      body: jsonEncode({'exit_position': exitPosition}),
    ).timeout(_timeout);
    if (res.statusCode != 200) throw Exception('Stop failed: ${res.body}');
  }

  static Future<void> forceExit() async {
    await http.post(
      Uri.parse('${ApiConfig.baseUrl}/autotrader/force-exit'),
      headers: _h,
    ).timeout(_timeout);
  }
}
