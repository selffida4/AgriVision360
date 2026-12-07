import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiFailure implements Exception {
  const ApiFailure(this.status, {this.fields = const {}, this.code});

  final int status;
  final Map<String, String> fields;
  final String? code;
}

class ApiClient {
  ApiClient({
    required String baseUrl,
    required this._client,
    required this._token,
  }) : _base = Uri.tryParse(baseUrl);

  final Uri? _base;
  final http.Client _client;
  final String? Function() _token;

  Future<Object?> send(
    String method,
    String path, {
    Map<String, Object?>? body,
    bool authenticated = false,
    Map<String, String>? query,
    bool includeEnvelope = false,
  }) async {
    final base = _base;
    if (base == null ||
        !base.hasAuthority ||
        base.userInfo.isNotEmpty ||
        base.hasQuery ||
        base.hasFragment ||
        !_isAllowed(base)) {
      throw const ApiFailure(0, code: 'configuration');
    }

    final uri = base.replace(
      path: base.path.replaceFirst(RegExp(r'/+$'), '') + path,
      queryParameters: query,
    );
    final request = http.Request(method, uri)
      ..followRedirects = false
      ..headers['Accept'] = 'application/json';
    if (authenticated) {
      final token = _token();
      if (token == null) throw const ApiFailure(401);
      request.headers['Authorization'] = 'Bearer $token';
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      response = await _send(request).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const ApiFailure(0, code: 'network');
    } on http.ClientException {
      throw const ApiFailure(0, code: 'network');
    }

    Map<String, Object?> decoded;
    try {
      decoded = jsonDecode(response.body) as Map<String, Object?>;
    } on FormatException {
      throw ApiFailure(response.statusCode);
    } on TypeError {
      throw ApiFailure(response.statusCode);
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final serverFields = decoded['errors'];
      final errors = <String, String>{};
      if (serverFields is Map<String, Object?>) {
        for (final MapEntry(:key, :value) in serverFields.entries) {
          if (value is List && value.isNotEmpty && value.first is String) {
            errors[key] = value.first as String;
          }
        }
      }
      throw ApiFailure(
        response.statusCode,
        fields: errors,
        code: decoded['code'] as String?,
      );
    }
    return includeEnvelope ? decoded : decoded['data'];
  }

  Future<http.Response> _send(http.Request request) async {
    return http.Response.fromStream(await _client.send(request));
  }

  bool _isAllowed(Uri uri) {
    return uri.scheme == 'https' ||
        (kDebugMode &&
            uri.scheme == 'http' &&
            const {'127.0.0.1', 'localhost', '10.0.2.2'}.contains(uri.host));
  }
}
