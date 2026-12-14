import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'api_exception.dart';

/// Talks to the Sadguru backend.
class ApiClient {
  ApiClient({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final http.Client _client;
  final String _baseUrl;

  static const Duration _timeout = Duration(seconds: 20);

  Future<Map<String, dynamic>> get(String path, {String? token}) =>
      _send('GET', path, token: token);

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) =>
      _send('POST', path, body: body, token: token);

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) =>
      _send('PUT', path, body: body, token: token);

  Future<Map<String, dynamic>> delete(String path, {String? token}) =>
      _send('DELETE', path, token: token);

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    final headers = <String, String>{
      'accept': 'application/json',
      if (body != null) 'content-type': 'application/json',
      if (token != null && token.isNotEmpty) 'authorization': 'Bearer $token',
    };

    late http.Response response;
    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);

      final streamed = await _client.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw ApiException('The server is slow. Please try again.');
    } on SocketException {
      throw ApiException('Cannot reach the server. Check your connection.');
    } on http.ClientException {
      throw ApiException('Cannot reach the server. Check your connection.');
    }

    final text = response.body;
    Map<String, dynamic> data = const <String, dynamic>{};
    if (text.isNotEmpty) {
      try {
        final decoded = jsonDecode(text);
        if (decoded is Map<String, dynamic>) data = decoded;
      } on FormatException {
        throw ApiException('The server sent an unexpected answer.',
            statusCode: response.statusCode);
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    final details = data['details'];
    final fields = <String, String>{};
    if (details is Map && details['fields'] is Map) {
      (details['fields'] as Map).forEach((key, value) {
        fields['$key'] = '$value';
      });
    }

    throw ApiException(
      (data['error'] as String?) ?? 'Request failed',
      statusCode: response.statusCode,
      fieldErrors: fields,
    );
  }

  Future<Map<String, dynamic>> postImage(
    String path, {
    required Uint8List bytes,
    required String contentType,
    required String method,
    String? token,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    final headers = <String, String>{
      'accept': 'application/json',
      'content-type': contentType,
      'x-payment-method': method,
      if (token != null && token.isNotEmpty) 'authorization': 'Bearer $token',
    };
    late http.Response response;
    try {
      final request = http.Request('POST', uri)..headers.addAll(headers);
      request.bodyBytes = bytes;
      final streamed = await _client.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw ApiException('The server is slow. Please try again.');
    } on SocketException catch (error) {
      throw ApiException('Cannot reach the server (${error.osError?.message ?? 'connection failed'}). '
          'Check the server is running and the app API address is correct.');
    } on http.ClientException catch (error) {
      throw ApiException('Upload failed: ${error.message}');
    }
    final text = response.body;
    Map<String, dynamic> data = const <String, dynamic>{};
    if (text.isNotEmpty) {
      try {
        final decoded = jsonDecode(text);
        if (decoded is Map<String, dynamic>) data = decoded;
      } on FormatException {
        throw ApiException('The server sent an unexpected answer.', statusCode: response.statusCode);
      }
    }
    if (response.statusCode >= 200 && response.statusCode < 300) return data;
    throw ApiException((data['error'] as String?) ?? 'Upload failed', statusCode: response.statusCode);
  }

  void close() => _client.close();
}
