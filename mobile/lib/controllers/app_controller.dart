import 'package:flutter/foundation.dart';

import '../models/categoria.dart';
import '../services/api_client.dart';

class AppController extends ChangeNotifier {
  final ApiClient api;
  Map<String, dynamic>? usuario;
  List<Categoria> categorias = [];
  bool starting = true;
  bool loading = false;
  String? error;
  bool restoreFailed = false;
  bool _disposed = false;
  AppController(this.api) {
    api.onExpired = () {
      usuario = null;
      categorias = [];
      _notify();
    };
  }
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  bool puede(String permiso) =>
      (usuario?['permisos'] as List? ?? []).contains(permiso);

  Future<void> initialize() async {
    starting = true;
    error = null;
    restoreFailed = false;
    _notify();
    try {
      if (await api.restore()) {
        usuario =
            await api.request('GET', '/api/auth/me') as Map<String, dynamic>;
        await load();
      }
    } on ApiException catch (e) {
      error = e.message;
      restoreFailed = e.status != 401;
    } catch (_) {
      error = 'No pudimos abrir la sesión guardada.';
      restoreFailed = true;
    } finally {
      starting = false;
      _notify();
    }
  }

  Future<void> authenticate(
    String correo,
    String contrasena, {
    String? nombre,
  }) async {
    final response = await api.request(
      'POST',
      nombre == null ? '/api/auth/login' : '/api/auth/registro',
      auth: false,
      data: {
        'correo': correo.trim(),
        'contrasena': contrasena,
        if (nombre != null) 'nombre': nombre.trim(),
      },
    ) as Map<String, dynamic>;
    await api.save(response);
    usuario = response['usuario'] as Map<String, dynamic>;
    error = null;
    categorias = [];
    _notify();
    await load();
  }

  Future<void> load() async {
    loading = true;
    error = null;
    _notify();
    try {
      final result = await api.request('GET', '/api/categorias') as List;
      if (usuario != null)
        categorias = result
            .map((e) => Categoria.fromJson(e as Map<String, dynamic>))
            .toList();
    } on ApiException catch (e) {
      error = e.message;
    } finally {
      loading = false;
      _notify();
    }
  }

  Future<void> save(String nombre, {int? id}) async {
    await api.request(
      id == null ? 'POST' : 'PUT',
      id == null ? '/api/categorias' : '/api/categorias/$id',
      data: {'nombre': nombre.trim()},
    );
    await load();
  }

  Future<void> remove(int id) async {
    await api.request('PATCH', '/api/categorias/$id/baja');
    await load();
  }

  Future<void> updateName(String nombre) async {
    usuario = await api.request(
      'PATCH',
      '/api/auth/me',
      data: {'nombre': nombre.trim()},
    ) as Map<String, dynamic>;
    _notify();
  }

  Future<void> changePassword(String actual, String nueva) async {
    await api.request(
      'PUT',
      '/api/auth/contrasena',
      data: {'contrasena_actual': actual, 'contrasena_nueva': nueva},
    );
    await _clear();
  }

  Future<void> logout() async {
    await api.request('POST', '/api/auth/logout');
    await _clear();
  }

  Future<void> _clear() async {
    await api.clear();
    usuario = null;
    categorias = [];
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    api.client.close();
    super.dispose();
  }
}
