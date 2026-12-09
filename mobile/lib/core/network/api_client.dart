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
    String? idempotencyKey,
  }) async {
    final uri = _uri(path, query);
    final request = http.Request(method, uri)
      ..followRedirects = false
      ..headers['Accept'] = 'application/json';
    if (authenticated) await _authorize(request);
    if(idempotencyKey!=null)request.headers['Idempotency-Key']=idempotencyKey;
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final response = await _send(request);
    return _decode(response, includeEnvelope);
  }

  Uri _uri(String path, Map<String, String>? query) {
    final base = _base;
    if (base == null ||
        !base.hasAuthority ||
        base.userInfo.isNotEmpty ||
        base.hasQuery ||
        base.hasFragment ||
        !_isAllowed(base)) {
      throw const ApiFailure(0, code: 'configuration');
    }

    return base.replace(
      path: base.path.replaceFirst(RegExp(r'/+$'), '') + path,
      queryParameters: query,
    );
  }

  Future<void> _authorize(http.BaseRequest request) async {
    final token = _token();
    if (token == null) throw const ApiFailure(401);
    request.headers['Authorization'] = 'Bearer $token';
  }

  Future<int> uploadPhoto(String path, Uint8List bytes, String key) async {
    final request = http.MultipartRequest('POST', _uri(path, null))
      ..followRedirects = false
      ..headers['Accept'] = 'application/json'
      ..fields['upload_key'] = key
      ..files.add(
        http.MultipartFile.fromBytes('image', bytes, filename: 'listing-photo'),
      );
    await _authorize(request);
    final row = _decode(await _send(request), false) as Map<String, Object?>;
    return row['id'] as int;
  }

  Future<Uint8List> readPhoto(String path) async {
    final request = http.Request('GET', _uri(path, null))
      ..followRedirects = false;
    await _authorize(request);
    final response = await _send(request);
    if (response.statusCode != 200) throw ApiFailure(response.statusCode);
    return response.bodyBytes;
  }

  Object? _decode(http.Response response, bool includeEnvelope) {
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

  Future<http.Response> _send(http.BaseRequest request) async {
    try {
      return await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const ApiFailure(0, code: 'network');
    } on http.ClientException {
      throw const ApiFailure(0, code: 'network');
    }
  }

  bool _isAllowed(Uri uri) {
    return uri.scheme == 'https' ||
        (kDebugMode &&
            uri.scheme == 'http' &&
            const {'127.0.0.1', 'localhost', '10.0.2.2'}.contains(uri.host));
  }
}
