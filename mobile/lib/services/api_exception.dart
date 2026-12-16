/// Único tipo de error que la capa de servicios entrega a controladores y vistas.
class ApiException implements Exception {
  /// Mensaje listo para mostrar al usuario.
  final String mensaje;

  /// Código HTTP; es nulo cuando no hubo respuesta (sin red o tiempo agotado).
  final int? estado;

  const ApiException(this.mensaje, {this.estado});

  const ApiException.sesionExpirada()
    : mensaje = 'Tu sesión terminó. Vuelve a ingresar.',
      estado = 401;

  const ApiException.respuestaInesperada({this.estado})
    : mensaje = 'El servicio devolvió una respuesta inesperada.';

  bool get noAutorizado => estado == 401;

  bool get sinRespuesta => estado == null;

  @override
  String toString() => 'ApiException($estado): $mensaje';
}
