import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../config/api_config.dart';

class UpstoxAuthService {
  static const _h = {'Content-Type': 'application/json'};
  static const _timeout = Duration(seconds: 15);

  /// Returns the Upstox OAuth URL to open in browser
  static Future<String> getAuthUrl() async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/trading/auth/url'),
      headers: _h,
    ).timeout(_timeout);
    if (res.statusCode == 200) {
      final d = jsonDecode(res.body) as Map<String,dynamic>;
      return d['url'] as String? ?? '';
    }
    throw Exception('Failed to get auth URL: ${res.statusCode}');
  }

  /// Opens Upstox login in browser/webview
  static Future<void> openLogin() async {
    final url = await getAuthUrl();
    if (url.isEmpty) throw Exception('Empty auth URL from server');
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      throw Exception('Cannot open browser');
    }
  }

  /// Called when deep-link callback arrives with ?code=...
  static Future<bool> exchangeCode(String code) async {
    final res = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/trading/auth/token'),
      headers: _h,
      body: jsonEncode({'code': code}),
    ).timeout(_timeout);
    return res.statusCode == 200;
  }

  /// Status check
  static Future<Map<String,dynamic>> getStatus() async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/trading/auth/status'),
      headers: _h,
    ).timeout(_timeout);
    if (res.statusCode == 200) return jsonDecode(res.body) as Map<String,dynamic>;
    return {'authenticated': false};
  }

  static Future<void> logout() async {
    await http.post(
      Uri.parse('${ApiConfig.baseUrl}/trading/auth/logout'),
      headers: _h,
    ).timeout(_timeout);
  }
}
