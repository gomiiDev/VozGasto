import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  final int? status;
  const ApiException(this.message, [this.status]);
  @override
  String toString() => message;
}

class ApiClient {
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );
  final http.Client client;
  final FlutterSecureStorage storage;
  String? access;
  String? refresh;
  Future<void>? _renewing;
  void Function()? onExpired;
  ApiClient({http.Client? client, FlutterSecureStorage? storage})
    : client = client ?? http.Client(),
      storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
          );

  Future<bool> restore() async {
    final saved = await storage.read(key: 'session');
    if (saved == null) return false;
    try {
      final data = jsonDecode(saved) as Map<String, dynamic>;
      access = data['access_token'] as String;
      refresh = data['refresh_token'] as String;
      return true;
    } on FormatException {
      await clear();
      return false;
    } on TypeError {
      await clear();
      return false;
    }
  }

  Future<void> save(Map<String, dynamic> data) async {
    await storage.write(
      key: 'session',
      value: jsonEncode({
        'access_token': data['access_token'],
        'refresh_token': data['refresh_token'],
      }),
    );
    access = data['access_token'] as String;
    refresh = data['refresh_token'] as String;
  }

  Future<void> clear() async {
    await storage.delete(key: 'session');
    access = null;
    refresh = null;
  }

  Future<dynamic> request(
    String method,
    String path, {
    Map<String, dynamic>? data,
    bool auth = true,
  }) async {
    final previous = access;
    var response = await _send(method, path, data, auth);
    final wrongPassword =
        path == '/api/auth/contrasena' &&
        response.body.contains('La contraseña actual es incorrecta');
    if (response.statusCode == 401 &&
        auth &&
        refresh != null &&
        !wrongPassword) {
      if (access == previous) {
        _renewing ??= _renew();
        try {
          await _renewing;
        } finally {
          _renewing = null;
        }
      }
      response = await _send(method, path, data, auth);
    }
    return _decode(response);
  }

  Future<void> _renew() async {
    final response = await _send('POST', '/api/auth/refresh', {
      'refresh_token': refresh,
    }, false);
    if (response.statusCode == 401) {
      await clear();
      onExpired?.call();
      throw const ApiException('Tu sesión terminó. Vuelve a ingresar.', 401);
    }
    await save(_decode(response) as Map<String, dynamic>);
  }

  Future<http.Response> _send(
    String method,
    String path,
    Map<String, dynamic>? data,
    bool auth,
  ) async {
    try {
      final request = http.Request(method, Uri.parse('$baseUrl$path'));
      request.headers['Content-Type'] = 'application/json';
      if (auth && access != null)
        request.headers['Authorization'] = 'Bearer $access';
      if (data != null) request.body = jsonEncode(data);
      return await (() async => http.Response.fromStream(
        await client.send(request),
      ))().timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const ApiException(
        'La conexión tardó demasiado. Inténtalo de nuevo.',
      );
    } on http.ClientException {
      throw const ApiException(
        'No pudimos conectar. Revisa tu conexión e inténtalo de nuevo.',
      );
    }
  }

  dynamic _decode(http.Response response) {
    dynamic body;
    try {
      body = response.body.isEmpty
          ? null
          : jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const ApiException(
        'El servicio devolvió una respuesta inesperada.',
      );
    }
    if (response.statusCode >= 400) {
      throw ApiException(
        body is Map
            ? body['detail'] as String? ?? 'No se pudo completar la operación.'
            : 'No se pudo completar la operación.',
        response.statusCode,
      );
    }
    return body;
  }
}
