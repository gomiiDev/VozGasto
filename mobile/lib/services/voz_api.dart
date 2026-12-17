import '../models/movimiento.dart';
import '../models/propuesta_voz.dart';
import 'api_client.dart';

/// Interpretación de frases (`/api/voz`). Requiere sesión.
class VozApi {
  VozApi(this._api);

  final ApiClient _api;

  /// Convierte una frase en una propuesta; el servidor no guarda nada (RN3).
  /// [hoy] es la fecha del teléfono, porque el servidor usa la hora UTC.
  Future<PropuestaVoz> interpretar(
    String texto, {
    required DateTime hoy,
  }) async => leerObjeto(
    await _api.enviar(
      'POST',
      '/api/voz/interpretar',
      cuerpo: {'texto': texto, 'fecha_local': fechaApi(hoy)},
    ),
    PropuestaVoz.fromJson,
  );
}
