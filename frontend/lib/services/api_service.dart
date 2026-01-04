import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'http://10.10.182.77:5000'; // PC's local IP

  static Future<Map<String, dynamic>> analyze(
      {
      required String transcript,
      required bool motion,
      required String time,
      required String locationType,
      required double lat,
      required double lng,
      required String phone}) async {
    final url = Uri.parse('$baseUrl/analyze');
    final payload = {
      'transcript': transcript,
      'motion': motion,
      'time': time,
      'locationType': locationType,
      'lat': lat,
      'lng': lng,
      'phone': phone,
    };

    print('Sending to API: $payload');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      ).timeout(const Duration(seconds: 50));

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('API error: ${response.statusCode} ${response.body}');
      }
    } catch (e) {
      print('API call exception: $e');
      rethrow;
    }
  }
}
