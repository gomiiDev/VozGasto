import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/tokens.dart';
import 'api_exception.dart';
import 'session_store.dart';

/// Cliente HTTP del backend.
///
/// Responsabilidades: adjuntar el access token, renovarlo una sola vez aunque
/// varias peticiones fallen a la vez, traducir Problem Details (RFC 9457) a
/// [ApiException] y avisar cuando la sesión deja de ser válida.
class ApiClient {
  ApiClient({
    required this._almacen,
    http.Client? cliente,
    String baseUrl = AppConfig.apiBaseUrl,
    DateTime Function()? reloj,
  }) : _cliente = cliente ?? http.Client(),
       _baseUrl = _normalizar(baseUrl),
       _reloj = reloj ?? DateTime.now;

  final SessionStore _almacen;
  final http.Client _cliente;
  String _baseUrl;
  final DateTime Function() _reloj;

  Tokens? _tokens;
  Future<void>? _renovacion;

  /// Se invoca cuando el servidor rechaza definitivamente la sesión.
  void Function()? alExpirarSesion;

  String get baseUrl => _baseUrl;

  /// Cambia el backend al que se envían las peticiones.
  void cambiarBaseUrl(String url) => _baseUrl = _normalizar(url);

  static String _normalizar(String url) {
    final limpia = url.trim();
    return limpia.endsWith('/')
        ? limpia.substring(0, limpia.length - 1)
        : limpia;
  }

  bool get tieneSesion => _tokens != null;

  DateTime ahora() => _reloj();

  Future<bool> restaurarSesion() async {
    _tokens = await _almacen.leer();
    return _tokens != null;
  }

  Future<void> guardarSesion(Tokens tokens) async {
    _tokens = tokens;
    await _almacen.guardar(tokens);
  }

  Future<void> borrarSesion() async {
    _tokens = null;
    await _almacen.borrar();
  }

  /// Envía una petición JSON y devuelve el cuerpo decodificado.
  ///
  /// Con [renovarSiRechaza] en falso, un 401 se entrega tal cual: sirve para
  /// operaciones donde 401 significa «credencial incorrecta» y no «token caducado».
  Future<dynamic> enviar(
    String metodo,
    String ruta, {
    Map<String, Object?>? cuerpo,
    bool autenticado = true,
    bool renovarSiRechaza = true,
  }) async {
    if (!autenticado) {
      return _decodificar(await _http(metodo, ruta, cuerpo, null));
    }
    final tokens = await _tokensVigentes();
    var respuesta = await _http(metodo, ruta, cuerpo, tokens.access);
    if (respuesta.statusCode == 401 && renovarSiRechaza) {
      // Si otra petición ya renovó los tokens, basta con reintentar.
      if (_tokens?.access == tokens.access) await _renovar();
      final renovados = _tokens;
      if (renovados == null) throw const ApiException.sesionExpirada();
      respuesta = await _http(metodo, ruta, cuerpo, renovados.access);
      if (respuesta.statusCode == 401) {
        await _expirar();
        throw const ApiException.sesionExpirada();
      }
    }
    return _decodificar(respuesta);
  }

  void cerrar() => _cliente.close();

  Future<Tokens> _tokensVigentes() async {
    final tokens = _tokens;
    if (tokens == null) throw const ApiException.sesionExpirada();
    if (tokens.caducaAntesDe(_reloj().add(AppConfig.margenRenovacion))) {
      await _renovar();
      final renovados = _tokens;
      if (renovados == null) throw const ApiException.sesionExpirada();
      return renovados;
    }
    return tokens;
  }

  /// Una sola renovación en curso, compartida por todas las peticiones.
  Future<void> _renovar() => _renovacion ??= _ejecutarRenovacion().whenComplete(
    () => _renovacion = null,
  );

  Future<void> _ejecutarRenovacion() async {
    final refresh = _tokens?.refresh;
    if (refresh == null) throw const ApiException.sesionExpirada();
    final respuesta = await _http('POST', '/api/auth/refresh', {
      'refresh_token': refresh,
    }, null);
    if (respuesta.statusCode == 401 || respuesta.statusCode == 400) {
      await _expirar();
      throw const ApiException.sesionExpirada();
    }
    final datos = _decodificar(respuesta);
    // Si mientras tanto se cerró la sesión, no se debe revivir.
    if (_tokens?.refresh != refresh) throw const ApiException.sesionExpirada();
    await guardarSesion(
      leerObjeto(datos, (j) => Tokens.desdeRespuesta(j, _reloj())),
    );
  }

  Future<void> _expirar() async {
    final habiaSesion = _tokens != null;
    await borrarSesion();
    if (habiaSesion) alExpirarSesion?.call();
  }

  Future<http.Response> _http(
    String metodo,
    String ruta,
    Map<String, Object?>? cuerpo,
    String? accessToken,
  ) async {
    final peticion = http.Request(metodo, Uri.parse('$_baseUrl$ruta'))
      ..headers['Accept'] = 'application/json';
    if (accessToken != null) {
      peticion.headers['Authorization'] = 'Bearer $accessToken';
    }
    if (cuerpo != null) {
      peticion.headers['Content-Type'] = 'application/json';
      peticion.body = jsonEncode(cuerpo);
    }
    try {
      final flujo = await _cliente
          .send(peticion)
          .timeout(AppConfig.tiempoEspera);
      return await http.Response.fromStream(flujo)
          .timeout(AppConfig.tiempoEspera);
    } on TimeoutException {
      throw const ApiException(
        'El servidor tardó demasiado. Inténtalo de nuevo.',
      );
    } on http.ClientException {
      throw const ApiException(
        'No pudimos conectar con el servidor. Revisa tu conexión e inténtalo de nuevo.',
      );
    }
  }

  dynamic _decodificar(http.Response respuesta) {
    final estado = respuesta.statusCode;
    dynamic cuerpo;
    if (respuesta.bodyBytes.isNotEmpty) {
      try {
        cuerpo = jsonDecode(utf8.decode(respuesta.bodyBytes));
      } on FormatException {
        if (estado < 400) {
          throw ApiException.respuestaInesperada(estado: estado);
        }
      }
    }
    if (estado >= 200 && estado < 300) return cuerpo;
    throw ApiException(_mensajeDeError(estado, cuerpo), estado: estado);
  }

  static String _mensajeDeError(int estado, dynamic cuerpo) {
    if (estado >= 500) {
      return 'El servicio no está disponible en este momento. Inténtalo más tarde.';
    }
    final detalle = cuerpo is Map ? cuerpo['detail'] : null;
    if (detalle is String && detalle.isNotEmpty) return detalle;
    return 'No se pudo completar la operación.';
  }
}

/// Convierte un objeto JSON en un modelo; un formato distinto al esperado se
/// informa como [ApiException] y no como un error de tipos sin controlar.
T leerObjeto<T>(dynamic datos, T Function(Map<String, dynamic> json) desde) {
  try {
    return desde(datos as Map<String, dynamic>);
  } on TypeError {
    throw const ApiException.respuestaInesperada();
  } on FormatException {
    throw const ApiException.respuestaInesperada();
  }
}

List<T> leerLista<T>(
  dynamic datos,
  T Function(Map<String, dynamic> json) desde,
) {
  try {
    return List.unmodifiable(
      (datos as List).map((item) => desde(item as Map<String, dynamic>)),
    );
  } on TypeError {
    throw const ApiException.respuestaInesperada();
  } on FormatException {
    throw const ApiException.respuestaInesperada();
  }
}
