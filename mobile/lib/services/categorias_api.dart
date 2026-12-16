import '../models/categoria.dart';
import 'api_client.dart';

/// Endpoints de categorías (`/api/categorias`). Requieren sesión.
class CategoriasApi {
  CategoriasApi(this._api);

  static const _ruta = '/api/categorias';

  final ApiClient _api;

  Future<List<Categoria>> listar() async =>
      leerLista(await _api.enviar('GET', _ruta), Categoria.fromJson);

  Future<Categoria> crear(String nombre) async => leerObjeto(
    await _api.enviar('POST', _ruta, cuerpo: {'nombre': nombre}),
    Categoria.fromJson,
  );

  Future<Categoria> renombrar(int id, String nombre) async => leerObjeto(
    await _api.enviar('PUT', '$_ruta/$id', cuerpo: {'nombre': nombre}),
    Categoria.fromJson,
  );

  Future<Categoria> darDeBaja(int id) async => leerObjeto(
    await _api.enviar('PATCH', '$_ruta/$id/baja'),
    Categoria.fromJson,
  );
}
