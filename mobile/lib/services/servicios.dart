import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import 'api_client.dart';
import 'auth_api.dart';
import 'categorias_api.dart';
import 'movimientos_api.dart';
import 'presupuesto_api.dart';
import 'servidor_store.dart';
import 'session_store.dart';

/// Composición de dependencias: un único [ApiClient] compartido por las APIs.
class Servicios {
  /// Usa un [ApiClient] ya configurado (por ejemplo, en pruebas).
  Servicios.desde(this.api, {ServidorStore? servidor})
    : auth = AuthApi(api),
      categorias = CategoriasApi(api),
      movimientos = MovimientosApi(api),
      presupuesto = PresupuestoApi(api),
      _servidor = servidor ?? ServidorEnMemoria();

  factory Servicios.crear({
    http.Client? cliente,
    SessionStore? almacen,
    ServidorStore? servidor,
    String baseUrl = AppConfig.apiBaseUrl,
  }) => Servicios.desde(
    ApiClient(
      almacen: almacen ?? SecureSessionStore(),
      cliente: cliente,
      baseUrl: baseUrl,
    ),
    servidor: servidor ?? SecureServidorStore(),
  );

  final ApiClient api;
  final AuthApi auth;
  final CategoriasApi categorias;
  final MovimientosApi movimientos;
  final PresupuestoApi presupuesto;
  final ServidorStore _servidor;

  String get servidorActual => api.baseUrl;

  /// Aplica la dirección del backend guardada en el teléfono, si existe.
  Future<void> cargarServidorGuardado() async {
    final guardado = await _servidor.leer();
    if (guardado != null && guardado.isNotEmpty) api.cambiarBaseUrl(guardado);
  }

  /// Los tokens de un servidor no sirven en otro: se descarta la sesión.
  Future<void> cambiarServidor(String url) async {
    await api.borrarSesion();
    api.cambiarBaseUrl(url);
    await _servidor.guardar(api.baseUrl);
  }

  void cerrar() => api.cerrar();
}
