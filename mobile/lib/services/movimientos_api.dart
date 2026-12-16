import '../models/movimiento.dart';
import 'api_client.dart';

/// Endpoints de movimientos (`/api/movimientos`). Requieren sesión.
class MovimientosApi {
  MovimientosApi(this._api);

  static const _ruta = '/api/movimientos';

  final ApiClient _api;

  /// Historial de un mes, filtrable por tipo y categoría (RF16).
  Future<List<Movimiento>> listar({
    required int anio,
    required int mes,
    TipoMovimiento? tipo,
    int? categoriaId,
  }) async {
    final consulta = Uri(
      queryParameters: {
        'anio': '$anio',
        'mes': '$mes',
        if (tipo != null) 'tipo': tipo.valor,
        if (categoriaId != null) 'categoria_id': '$categoriaId',
      },
    ).query;
    return leerLista(
      await _api.enviar('GET', '$_ruta?$consulta'),
      Movimiento.fromJson,
    );
  }

  Future<Movimiento> crear(MovimientoDatos datos) async => leerObjeto(
    await _api.enviar('POST', _ruta, cuerpo: datos.toJson()),
    Movimiento.fromJson,
  );

  Future<Movimiento> actualizar(int id, MovimientoDatos datos) async =>
      leerObjeto(
        await _api.enviar('PUT', '$_ruta/$id', cuerpo: datos.toJson()),
        Movimiento.fromJson,
      );

  Future<void> eliminar(int id) => _api.enviar('DELETE', '$_ruta/$id');
}
