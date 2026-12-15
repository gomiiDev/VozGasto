import '../models/presupuesto.dart';
import 'api_client.dart';

/// Resumen del mes (`/api/presupuesto`) y límites (`/api/limites`).
class PresupuestoApi {
  PresupuestoApi(this._api);

  static const _rutaLimites = '/api/limites';

  final ApiClient _api;

  static String _periodo(int anio, int mes) => 'anio=$anio&mes=$mes';

  Future<ResumenMes> resumen({required int anio, required int mes}) async =>
      leerObjeto(
        await _api.enviar('GET', '/api/presupuesto?${_periodo(anio, mes)}'),
        ResumenMes.fromJson,
      );

  Future<List<Limite>> limites({required int anio, required int mes}) async =>
      leerLista(
        await _api.enviar('GET', '$_rutaLimites?${_periodo(anio, mes)}'),
        Limite.fromJson,
      );

  Future<Limite> crearLimite({
    required int categoriaId,
    required int anio,
    required int mes,
    required double monto,
  }) async => leerObjeto(
    await _api.enviar(
      'POST',
      _rutaLimites,
      cuerpo: {
        'categoria_id': categoriaId,
        'anio': anio,
        'mes': mes,
        'monto_limite': double.parse(monto.toStringAsFixed(2)),
      },
    ),
    Limite.fromJson,
  );

  Future<Limite> cambiarLimite(int id, double monto) async => leerObjeto(
    await _api.enviar(
      'PUT',
      '$_rutaLimites/$id',
      cuerpo: {'monto_limite': double.parse(monto.toStringAsFixed(2))},
    ),
    Limite.fromJson,
  );

  Future<void> eliminarLimite(int id) =>
      _api.enviar('DELETE', '$_rutaLimites/$id');
}
