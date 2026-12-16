import '../models/tokens.dart';
import '../models/usuario.dart';
import 'api_client.dart';
import 'api_exception.dart';

/// Endpoints de cuenta y sesión (`/api/auth`).
class AuthApi {
  AuthApi(this._api);

  final ApiClient _api;

  set alExpirarSesion(void Function()? callback) =>
      _api.alExpirarSesion = callback;

  Future<bool> restaurarSesion() => _api.restaurarSesion();

  Future<Usuario> registrar({
    required String nombre,
    required String correo,
    required String contrasena,
  }) => _iniciarSesion('/api/auth/registro', {
    'nombre': nombre,
    'correo': correo,
    'contrasena': contrasena,
  });

  Future<Usuario> ingresar({
    required String correo,
    required String contrasena,
  }) => _iniciarSesion('/api/auth/login', {
    'correo': correo,
    'contrasena': contrasena,
  });

  Future<Usuario> perfil() async =>
      leerObjeto(await _api.enviar('GET', '/api/auth/me'), Usuario.fromJson);

  Future<Usuario> actualizarNombre(String nombre) async => leerObjeto(
    await _api.enviar('PATCH', '/api/auth/me', cuerpo: {'nombre': nombre}),
    Usuario.fromJson,
  );

  /// El servidor revoca todas las sesiones, así que también se borra la local.
  Future<void> cambiarContrasena({
    required String actual,
    required String nueva,
  }) async {
    await _api.enviar(
      'PUT',
      '/api/auth/contrasena',
      cuerpo: {'contrasena_actual': actual, 'contrasena_nueva': nueva},
      // Aquí 401 significa «contraseña actual incorrecta», no token caducado.
      renovarSiRechaza: false,
    );
    await _api.borrarSesion();
  }

  /// Cierra la sesión en el servidor y siempre la borra del teléfono, aunque
  /// no haya conexión: sin tokens locales nadie puede seguir usándola.
  Future<void> cerrarSesion() async {
    try {
      if (_api.tieneSesion) await _api.enviar('POST', '/api/auth/logout');
    } on ApiException {
      // El refresh token caduca solo en el servidor; localmente ya no existe.
    } finally {
      await _api.borrarSesion();
    }
  }

  Future<void> olvidarSesionLocal() => _api.borrarSesion();

  Future<Usuario> _iniciarSesion(
    String ruta,
    Map<String, Object?> cuerpo,
  ) async {
    final datos = await _api.enviar(
      'POST',
      ruta,
      cuerpo: cuerpo,
      autenticado: false,
    );
    final (tokens, usuario) = leerObjeto(
      datos,
      (json) => (
        Tokens.desdeRespuesta(json, _api.ahora()),
        Usuario.fromJson(json['usuario'] as Map<String, dynamic>),
      ),
    );
    await _api.guardarSesion(tokens);
    return usuario;
  }
}
