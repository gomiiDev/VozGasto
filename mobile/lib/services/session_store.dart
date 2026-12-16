import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/tokens.dart';

/// Persistencia de los tokens de la sesión.
abstract interface class SessionStore {
  Future<Tokens?> leer();
  Future<void> guardar(Tokens tokens);
  Future<void> borrar();
}

/// Guarda los tokens cifrados con el Keystore de Android.
class SecureSessionStore implements SessionStore {
  static const _clave = 'vozgasto.sesion';

  final FlutterSecureStorage _storage;

  SecureSessionStore([FlutterSecureStorage? storage])
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
          );

  @override
  Future<Tokens?> leer() async {
    try {
      final guardado = await _storage.read(key: _clave);
      if (guardado == null) return null;
      return Tokens.fromJson(jsonDecode(guardado) as Map<String, dynamic>);
    } catch (_) {
      // Datos corruptos o Keystore restablecido (por ejemplo, tras restaurar
      // una copia del teléfono): se descarta la sesión y se pide ingresar.
      await borrar();
      return null;
    }
  }

  @override
  Future<void> guardar(Tokens tokens) =>
      _storage.write(key: _clave, value: jsonEncode(tokens.toJson()));

  @override
  Future<void> borrar() async {
    try {
      await _storage.delete(key: _clave);
    } catch (_) {
      // Si el almacenamiento no responde no hay nada más que limpiar.
    }
  }
}
