import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Recuerda la dirección del backend elegida en el teléfono (solo pruebas locales).
abstract interface class ServidorStore {
  Future<String?> leer();
  Future<void> guardar(String url);
}

class SecureServidorStore implements ServidorStore {
  static const _clave = 'vozgasto.servidor';

  final FlutterSecureStorage _storage;

  SecureServidorStore([FlutterSecureStorage? storage])
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
          );

  @override
  Future<String?> leer() async {
    try {
      return await _storage.read(key: _clave);
    } catch (_) {
      return null; // Sin dato válido se usa la URL compilada.
    }
  }

  @override
  Future<void> guardar(String url) async {
    try {
      await _storage.write(key: _clave, value: url);
    } catch (_) {
      // Si no se puede recordar, la dirección igual se usa en esta ejecución.
    }
  }
}

class ServidorEnMemoria implements ServidorStore {
  String? _url;

  @override
  Future<String?> leer() async => _url;

  @override
  Future<void> guardar(String url) async => _url = url;
}
