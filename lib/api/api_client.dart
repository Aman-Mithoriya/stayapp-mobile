import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config.dart';
import 'auth_store.dart';

class ApiException implements Exception {
  final String message;
  final int? status;
  ApiException(this.message, [this.status]);

  @override
  String toString() => message;
}

class ApiClient {
  static final http.Client _client = http.Client();

  static Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('${AppConfig.baseUrl}/api/v1$path');
    return query == null ? uri : uri.replace(queryParameters: query);
  }

  static Map<String, String> _headers() => {
        'Content-Type': 'application/json',
        if (AuthStore.token != null) 'Authorization': 'Bearer ${AuthStore.token}',
      };

  static Future<dynamic> get(String path, {Map<String, String>? query}) {
    return _send(() => _client.get(_uri(path, query), headers: _headers()));
  }

  static Future<dynamic> post(String path, {Object? body}) {
    return _send(() => _client.post(
          _uri(path),
          headers: _headers(),
          body: jsonEncode(body ?? <String, dynamic>{}),
        ));
  }

  static Future<dynamic> _send(Future<http.Response> Function() call) async {
    http.Response res;
    try {
      res = await call().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw ApiException('Server is not responding. Please try again.');
    } on SocketException {
      throw ApiException(
          'Cannot reach the server. Is the backend running and API_BASE_URL correct?');
    } on http.ClientException {
      throw ApiException('Network error. Please check your connection.');
    }

    final text = utf8.decode(res.bodyBytes);
    dynamic data;
    if (text.isNotEmpty) {
      try {
        data = jsonDecode(text);
      } catch (_) {
        data = null;
      }
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return data;
    }

    // Token missing/expired on a protected call: log out, UI goes back to login.
    if (res.statusCode == 401 && AuthStore.token != null) {
      await AuthStore.clear();
      throw ApiException('Session expired. Please log in again.', 401);
    }

    String message = 'Something went wrong (${res.statusCode})';
    if (data is Map) {
      final m = data['message'] ?? data['error'];
      if (m is String && m.isNotEmpty) message = m;
    }
    throw ApiException(message, res.statusCode);
  }
}
