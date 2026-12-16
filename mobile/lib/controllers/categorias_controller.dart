import 'package:flutter/foundation.dart';

import '../models/categoria.dart';
import '../services/api_exception.dart';
import '../services/categorias_api.dart';
import '../utils/texto.dart';

enum FiltroCategoria {
  todas('Todas'),
  personales('Mías'),
  predefinidas('Predefinidas'),
  eliminadas('Eliminadas');

  const FiltroCategoria(this.etiqueta);
  final String etiqueta;

  bool incluye(Categoria categoria) => switch (this) {
    FiltroCategoria.todas => categoria.activa,
    FiltroCategoria.personales => categoria.activa && !categoria.predefinida,
    FiltroCategoria.predefinidas => categoria.activa && categoria.predefinida,
    FiltroCategoria.eliminadas => !categoria.activa,
  };
}

/// Categorías de la cuenta autenticada. Se crea al ingresar y se libera al
/// salir, así nunca quedan datos de una cuenta visibles para otra.
class CategoriasController extends ChangeNotifier {
  CategoriasController(this._api);

  final CategoriasApi _api;
  bool _liberado = false;

  List<Categoria> _categorias = const [];
  bool _cargando = false;
  bool _cargadaAlgunaVez = false;
  String? _error;
  FiltroCategoria _filtro = FiltroCategoria.todas;
  String _busqueda = '';

  bool get cargando => _cargando;
  bool get cargadaAlgunaVez => _cargadaAlgunaVez;
  String? get error => _error;
  FiltroCategoria get filtro => _filtro;
  String get busqueda => _busqueda;

  int get personalesActivas =>
      _categorias.where((c) => c.activa && !c.predefinida).length;
  int get predefinidas => _categorias.where((c) => c.predefinida).length;
  int get eliminadas => _categorias.where((c) => !c.activa).length;

  /// Todas las categorías cargadas, sin filtros.
  List<Categoria> get todas => _categorias;

  /// Categorías en las que se puede registrar un gasto o poner un límite.
  List<Categoria> get activas =>
      _categorias.where((c) => c.activa).toList(growable: false);

  /// Categorías que coinciden con el filtro y la búsqueda (sin tildes).
  List<Categoria> get visibles {
    final clave = normalizarTexto(_busqueda);
    return _categorias
        .where((c) => _filtro.incluye(c) && c.clave.contains(clave))
        .toList(growable: false);
  }

  Future<void> cargar() async {
    if (_cargando) return;
    _cargando = true;
    _error = null;
    _notificar();
    try {
      _categorias = await _api.listar();
      _cargadaAlgunaVez = true;
    } on ApiException catch (error) {
      _error = error.mensaje;
    } finally {
      _cargando = false;
      _notificar();
    }
  }

  void cambiarFiltro(FiltroCategoria filtro) {
    if (filtro == _filtro) return;
    _filtro = filtro;
    _notificar();
  }

  void buscar(String texto) {
    if (texto == _busqueda) return;
    _busqueda = texto;
    _notificar();
  }

  /// Propaga [ApiException] para mostrar el error dentro del formulario.
  Future<Categoria> crear(String nombre) async {
    final creada = await _api.crear(compactarEspacios(nombre));
    _categorias = [..._categorias, creada];
    _notificar();
    return creada;
  }

  Future<Categoria> renombrar(Categoria categoria, String nombre) async {
    final actualizada = await _api.renombrar(
      categoria.id,
      compactarEspacios(nombre),
    );
    _reemplazar(actualizada);
    return actualizada;
  }

  Future<Categoria> darDeBaja(Categoria categoria) async {
    final eliminada = await _api.darDeBaja(categoria.id);
    _reemplazar(eliminada);
    return eliminada;
  }

  void _reemplazar(Categoria nueva) {
    _categorias = [
      for (final categoria in _categorias)
        if (categoria.id == nueva.id) nueva else categoria,
    ];
    _notificar();
  }

  void _notificar() {
    if (!_liberado) notifyListeners();
  }

  @override
  void dispose() {
    _liberado = true;
    super.dispose();
  }
}
