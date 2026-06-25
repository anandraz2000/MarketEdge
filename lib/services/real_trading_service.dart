import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/trading_models.dart';

class RealTradingService {
  static const _h = {'Content-Type': 'application/json'};
  static const _timeout = Duration(seconds: 20);

  static Future<List<Map<String,dynamic>>> getPositions() async {
    final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/trading/positions'), headers: _h).timeout(_timeout);
    if (res.statusCode != 200) throw Exception('${res.statusCode}');
    final d = jsonDecode(res.body) as Map<String,dynamic>;
    return ((d['positions'] as List?)?.cast<Map<String,dynamic>>()) ?? [];
  }

  static Future<OrderResult> placeOrder({
    required String instrumentToken,
    required String side,
    required int quantity,
    required String product,
  }) async {
    final res = await http.post(Uri.parse('${ApiConfig.baseUrl}/trading/order'),
      headers: _h,
      body: jsonEncode({
        'instrument_token': instrumentToken,
        'side': side,
        'quantity': quantity,
        'product': product,
        'order_type': 'MARKET',
      })).timeout(_timeout);
    if (res.statusCode != 200) throw Exception(res.body);
    return OrderResult.fromJson(jsonDecode(res.body) as Map<String,dynamic>);
  }

  static Future<List<Map<String,dynamic>>> getOrders() async {
    final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/trading/orders'), headers: _h).timeout(_timeout);
    if (res.statusCode != 200) throw Exception('${res.statusCode}');
    final d = jsonDecode(res.body) as Map<String,dynamic>;
    return ((d['orders'] as List?)?.cast<Map<String,dynamic>>()) ?? [];
  }
}
