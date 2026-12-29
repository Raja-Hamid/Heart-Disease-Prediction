import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/prediction_result.dart';

/// A failed request, with a message that can be shown to the user.
class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ApiService {
  ApiService({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      baseUrl = (baseUrl ?? defaultBaseUrl).replaceFirst(RegExp(r'/+$'), '');

  static const _timeout = Duration(seconds: 10);
  static const _configuredUrl = String.fromEnvironment('API_URL');

  final http.Client _client;
  final String baseUrl;

  /// Set with `--dart-define=API_URL=http://<computer's address>:8000`, which a
  /// physical phone needs. Otherwise this is the computer running the app;
  /// the Android emulator reaches that through 10.0.2.2.
  static String get defaultBaseUrl {
    if (_configuredUrl.isNotEmpty) return _configuredUrl;
    final isAndroid =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return isAndroid ? 'http://10.0.2.2:8000' : 'http://127.0.0.1:8000';
  }

  Future<PredictionResult> predict(Map<String, num> input) async {
    final url = Uri.tryParse('$baseUrl/predict');
    if (url == null || !url.isScheme('http') && !url.isScheme('https')) {
      throw ApiException(
        'The server address "$baseUrl" is not valid. It must start with '
        'http:// or https://.',
      );
    }

    final http.Response response;
    try {
      response = await _client
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(input),
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw const ApiException('The prediction server took too long to reply.');
    } on Exception catch (e) {
      debugPrint('Request to $baseUrl failed: $e');
      throw const ApiException(
        'Could not reach the prediction server. Check that it is running.',
      );
    }

    if (response.statusCode == 422) {
      debugPrint('Rejected input: ${response.body}');
      throw const ApiException('The server rejected one of the values.');
    }
    if (response.statusCode != 200) {
      debugPrint('Server error ${response.statusCode}: ${response.body}');
      throw ApiException(
        'The prediction server had a problem (error ${response.statusCode}).',
      );
    }

    try {
      return PredictionResult.fromJson(jsonDecode(response.body));
    } on FormatException catch (e) {
      debugPrint('Unexpected response: $e');
      throw const ApiException('The server sent an unexpected reply.');
    }
  }

  void close() => _client.close();
}
