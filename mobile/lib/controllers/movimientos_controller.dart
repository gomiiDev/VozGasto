import 'package:flutter/foundation.dart';

import '../models/movimiento.dart';
import '../services/api_exception.dart';
import '../services/movimientos_api.dart';
import '../utils/texto.dart';

/// Historial de movimientos de un mes (CU18, RF16) y su registro, edición y
/// eliminación (CU06 a CU09). Se crea al ingresar y se libera al salir.
class MovimientosController extends ChangeNotifier {
  MovimientosController(this._api, {DateTime Function()? reloj, this.alCambiar})
    : _reloj = reloj ?? DateTime.now {
    final hoy = _reloj();
    _mes = DateTime(hoy.year, hoy.month);
  }

  final MovimientosApi _api;
  final DateTime Function() _reloj;

  /// Avisa que cambió algún movimiento, para recalcular saldos (CU15).
  final VoidCallback? alCambiar;

  bool _liberado = false;
  late DateTime _mes;
  List<Movimiento> _movimientos = const [];
  TipoMovimiento? _tipo;
  int? _categoriaId;
  String _busqueda = '';
  bool _cargando = false;
  bool _cargadoAlgunaVez = false;
  String? _error;
  int _version = 0;

  DateTime get mes => _mes;
  TipoMovimiento? get tipo => _tipo;
  int? get categoriaId => _categoriaId;
  String get busqueda => _busqueda;
  bool get cargando => _cargando;
  bool get cargadoAlgunaVez => _cargadoAlgunaVez;
  String? get error => _error;

  bool get esMesActual {
    final hoy = _reloj();
    return _mes.year == hoy.year && _mes.month == hoy.month;
  }

  bool get hayFiltros =>
      _tipo != null || _categoriaId != null || _busqueda.isNotEmpty;

  /// Movimientos del mes que coinciden con los filtros y la búsqueda local.
  List<Movimiento> get visibles {
    final clave = normalizarTexto(_busqueda);
    if (clave.isEmpty) return _movimientos;
    return _movimientos
        .where(
          (m) => normalizarTexto(
            '${m.titulo} ${m.categoria ?? ''} ${m.fuente ?? ''}',
          ).contains(clave),
        )
        .toList(growable: false);
  }

  double get ingresos => _suma(TipoMovimiento.ingreso);
  double get gastos => _suma(TipoMovimiento.gasto);

  double _suma(TipoMovimiento tipo) => _movimientos
      .where((m) => m.tipo == tipo)
      .fold(0.0, (total, m) => total + m.monto);

  Future<void> cargar() async {
    final version = ++_version;
    _cargando = true;
    _error = null;
    _notificar();
    try {
      final lista = await _api.listar(
        anio: _mes.year,
        mes: _mes.month,
        tipo: _tipo,
        categoriaId: _categoriaId,
      );
      // Si mientras tanto se cambió de mes o de filtro, esta respuesta sobra.
      if (version != _version) return;
      _movimientos = lista;
      _cargadoAlgunaVez = true;
    } on ApiException catch (error) {
      if (version == _version) _error = error.mensaje;
    } finally {
      if (version == _version) {
        _cargando = false;
        _notificar();
      }
    }
  }

  Future<void> cambiarMes(int delta) {
    final nuevo = DateTime(_mes.year, _mes.month + delta);
    final hoy = _reloj();
    // RN1: no hay movimientos futuros.
    if (nuevo.isAfter(DateTime(hoy.year, hoy.month))) return Future.value();
    _mes = nuevo;
    return cargar();
  }

  Future<void> filtrarPorTipo(TipoMovimiento? tipo) {
    if (tipo == _tipo) return Future.value();
    _tipo = tipo;
    // Los ingresos no tienen categoría (RF3).
    if (tipo == TipoMovimiento.ingreso) _categoriaId = null;
    return cargar();
  }

  Future<void> filtrarPorCategoria(int? categoriaId) {
    if (categoriaId == _categoriaId) return Future.value();
    _categoriaId = categoriaId;
    if (categoriaId != null && _tipo == TipoMovimiento.ingreso) _tipo = null;
    return cargar();
  }

  void buscar(String texto) {
    if (texto == _busqueda) return;
    _busqueda = texto;
    _notificar();
  }

  /// Propaga [ApiException] para mostrar el error dentro del formulario.
  Future<Movimiento> registrar(MovimientoDatos datos) async {
    final creado = await _api.crear(datos);
    await _despuesDeCambiar();
    return creado;
  }

  Future<Movimiento> editar(
    Movimiento movimiento,
    MovimientoDatos datos,
  ) async {
    final actualizado = await _api.actualizar(movimiento.id, datos);
    await _despuesDeCambiar();
    return actualizado;
  }

  Future<void> eliminar(Movimiento movimiento) async {
    await _api.eliminar(movimiento.id);
    _movimientos = [
      for (final m in _movimientos)
        if (m.id != movimiento.id) m,
    ];
    _notificar();
    alCambiar?.call();
  }

  Future<void> _despuesDeCambiar() async {
    alCambiar?.call();
    await cargar();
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
