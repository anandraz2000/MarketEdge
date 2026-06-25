import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/trading_models.dart';

class MarketService {
  static const _h = {'Content-Type': 'application/json'};
  static const _timeout = Duration(seconds: 20);

  static Future<Signal?> getLatestSignal() async {
    try {
      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/signals/latest'), headers: _h).timeout(_timeout);
      if (res.statusCode == 200) {
        final d = jsonDecode(res.body) as Map<String,dynamic>;
        return Signal.fromJson(d['signal'] as Map<String,dynamic>? ?? d);
      }
    } catch (_) {}
    return null;
  }

  static Future<MarketData?> getMarket() async {
    try {
      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/market'), headers: _h).timeout(_timeout);
      if (res.statusCode == 200) {
        return MarketData.fromJson(jsonDecode(res.body) as Map<String,dynamic>);
      }
    } catch (_) {}
    return null;
  }

  static Future<Map<String,dynamic>?> getAutoConfig() async {
    try {
      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/autotrader/auto-config'), headers: _h).timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(res.body) as Map<String,dynamic>;
    } catch (_) {}
    return null;
  }
}
