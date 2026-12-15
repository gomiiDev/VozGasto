import 'package:flutter/foundation.dart';

import '../models/movimiento.dart';
import '../models/presupuesto.dart';
import '../services/api_exception.dart';
import '../services/movimientos_api.dart';
import '../services/presupuesto_api.dart';

/// Datos del mes en curso para Inicio y Presupuesto: saldo disponible total
/// y por categoría (CU14), límites (CU13) y últimos movimientos.
class ResumenController extends ChangeNotifier {
  ResumenController(
    this._presupuesto,
    this._movimientos, {
    DateTime Function()? reloj,
  }) : _reloj = reloj ?? DateTime.now;

  static const cantidadRecientes = 5;

  final PresupuestoApi _presupuesto;
  final MovimientosApi _movimientos;
  final DateTime Function() _reloj;
  bool _liberado = false;

  ResumenMes? _resumen;
  List<Limite> _limites = const [];
  List<Movimiento> _recientes = const [];
  bool _cargando = false;
  String? _error;
  int _version = 0;

  ResumenMes? get resumen => _resumen;
  List<Limite> get limites => _limites;
  List<Movimiento> get recientes => _recientes;
  bool get cargando => _cargando;
  String? get error => _error;

  DateTime get mes {
    final hoy = _reloj();
    return DateTime(hoy.year, hoy.month);
  }

  Limite? limiteDe(int categoriaId) =>
      _limites.where((l) => l.categoriaId == categoriaId).firstOrNull;

  Future<void> cargar() async {
    final version = ++_version;
    _cargando = true;
    _error = null;
    _notificar();
    final mes = this.mes;
    try {
      final resultados = await Future.wait([
        _presupuesto.resumen(anio: mes.year, mes: mes.month),
        _presupuesto.limites(anio: mes.year, mes: mes.month),
        _movimientos.listar(anio: mes.year, mes: mes.month),
      ]);
      // Una carga más nueva ya está en curso: esta queda obsoleta.
      if (version != _version) return;
      _resumen = resultados[0] as ResumenMes;
      _limites = resultados[1] as List<Limite>;
      _recientes = (resultados[2] as List<Movimiento>)
          .take(cantidadRecientes)
          .toList(growable: false);
    } on ApiException catch (error) {
      if (version == _version) _error = error.mensaje;
    } finally {
      if (version == _version) {
        _cargando = false;
        _notificar();
      }
    }
  }

  /// Define o cambia el límite de una categoría en el mes en curso (CU13).
  /// Propaga [ApiException] para mostrar el error dentro del formulario.
  Future<void> guardarLimite(int categoriaId, double monto) async {
    final existente = limiteDe(categoriaId);
    if (existente == null) {
      final mes = this.mes;
      await _presupuesto.crearLimite(
        categoriaId: categoriaId,
        anio: mes.year,
        mes: mes.month,
        monto: monto,
      );
    } else {
      await _presupuesto.cambiarLimite(existente.id, monto);
    }
    await cargar();
  }

  Future<void> quitarLimite(int categoriaId) async {
    final existente = limiteDe(categoriaId);
    if (existente == null) return;
    await _presupuesto.eliminarLimite(existente.id);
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
