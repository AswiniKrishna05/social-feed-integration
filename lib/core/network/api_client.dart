import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiClient {
  static const String baseUrl = "https://api.socialverseapp.com";
  static const String fallbackBaseUrl = "http://3.95.37.242"; // IP fallback for DNS issues

  /// GET request with fallback
  static Future<Map<String, dynamic>> getRequest(String endpoint) async {
    // Try primary URL first
    try {
      return await _makeRequest(baseUrl, endpoint);
    } catch (e) {
      print(" Primary URL failed: $e");
      
      // If it's a DNS/host lookup error, try fallback IP
      if (e.toString().contains('Failed host lookup') || 
          e.toString().contains('No address associated')) {
        print(" Trying fallback IP address...");
        try {
          return await _makeRequest(fallbackBaseUrl, endpoint, useHostHeader: true);
        } catch (fallbackError) {
          print(" Fallback also failed: $fallbackError");
          throw Exception("Both primary and fallback URLs failed. Primary: $e, Fallback: $fallbackError");
        }
      } else {
        rethrow;
      }
    }
  }

  /// Internal method to make HTTP request
  static Future<Map<String, dynamic>> _makeRequest(String baseUrl, String endpoint, {bool useHostHeader = false}) async {
    final url = Uri.parse("$baseUrl$endpoint");
    
    print(" API Request: $url");
    print(" Full URL: $url");
    if (useHostHeader) {
      print(" Using Host header: api.socialverseapp.com");
    }

    final headers = useHostHeader ? <String, String>{'Host': 'api.socialverseapp.com'} : <String, String>{};
    final response = await http.get(url, headers: headers);
    
    print("Response Status: ${response.statusCode}");
    print(" Response Headers: ${response.headers}");
    print(" Response Body: ${response.body}");

    if (response.statusCode == 200) {
      final decodedResponse = jsonDecode(response.body) as Map<String, dynamic>;
      print(" Decoded Response: $decodedResponse");
      return decodedResponse;
    } else {
      print(" Server Error: ${response.statusCode} - ${response.body}");
      throw Exception("Server error: ${response.statusCode} - ${response.body}");
    }
  }
}
