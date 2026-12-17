import 'dart:async';

import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../models/movimiento.dart';
import '../models/propuesta_voz.dart';
import '../services/api_exception.dart';
import '../services/reconocedor_voz.dart';
import '../services/voz_api.dart';

enum EstadoVoz {
  /// Espera que la persona toque el micrófono.
  listo,
  preparando,
  escuchando,
  interpretando,

  /// Hay una propuesta para confirmar, corregir o descartar.
  propuesta,

  /// La voz o el servidor no respondieron: toca escribirlo (RNF7).
  escribir,
}

/// Registro de un movimiento por voz (CU10): escucha, interpreta y guarda
/// solo si la persona confirma (RN3).
class VozController extends ChangeNotifier {
  VozController(
    this._reconocedor,
    this._api, {
    required this.alGuardar,
    DateTime Function()? reloj,
    this.espera = AppConfig.esperaVoz,
  }) : _reloj = reloj ?? DateTime.now;

  static const mensajeSinPermiso =
      'Necesitamos el micrófono para escucharte. Actívalo en Ajustes › '
      'Aplicaciones › Voz Gasto › Permisos, o escribe el movimiento.';
  static const mensajeNoDisponible =
      'Este teléfono no tiene reconocimiento de voz. Puedes escribir el '
      'movimiento.';
  static const mensajeSinVoz = 'No te escuché bien. Inténtalo de nuevo.';

  /// El servidor acepta frases de hasta 200 caracteres.
  static const _longitudMaxima = 200;

  final ReconocedorVoz _reconocedor;
  final VozApi _api;
  final Future<Movimiento> Function(MovimientoDatos datos) alGuardar;
  final DateTime Function() _reloj;

  /// Cuánto se espera al servicio de voz o al servidor antes del plan B.
  final Duration espera;

  EstadoVoz _estado = EstadoVoz.listo;
  String _texto = '';
  String? _mensaje;
  PropuestaVoz? _propuesta;
  bool _guardando = false;
  bool _liberado = false;
  Timer? _vigilante;

  /// Cambia en cada dictado: lo que llegue de uno anterior se ignora.
  int _version = 0;

  EstadoVoz get estado => _estado;

  /// Texto reconocido hasta ahora.
  String get texto => _texto;

  /// Explicación para mostrar en la pantalla; nulo si no hay.
  String? get mensaje => _mensaje;
  PropuestaVoz? get propuesta => _propuesta;
  bool get guardando => _guardando;

  /// Datos con los que se abre el formulario si la persona prefiere escribir.
  MovimientoBorrador? get borrador => _estado == EstadoVoz.escribir
      ? MovimientoBorrador.conTexto(_texto, hoy: _reloj())
      : _propuesta?.borrador;

  Future<void> dictar() async {
    if (_estado != EstadoVoz.listo) return;
    final version = ++_version;
    _texto = '';
    _propuesta = null;
    _cambiar(EstadoVoz.preparando);
    final disponibilidad = await _reconocedor.preparar();
    if (!_vigente(version)) return;
    switch (disponibilidad) {
      case DisponibilidadVoz.sinPermiso:
        return _cambiar(EstadoVoz.listo, mensajeSinPermiso);
      case DisponibilidadVoz.noDisponible:
        return _cambiar(EstadoVoz.listo, mensajeNoDisponible);
      case DisponibilidadVoz.lista:
        break;
    }
    _cambiar(EstadoVoz.escuchando);
    _vigilar(version, ReconocedorDelTelefono.duracionMaxima + espera);
    await _reconocedor.escuchar(
      alReconocer: (texto, {required esFinal}) {
        if (!_escuchando(version)) return;
        _texto = texto;
        if (esFinal) {
          unawaited(_interpretar(version));
        } else {
          _notificar();
        }
      },
      alFallar: (falla) {
        if (!_escuchando(version)) return;
        if (falla == FallaVoz.servicio) {
          _cambiar(EstadoVoz.escribir);
        } else if (_texto.trim().isEmpty) {
          _cambiar(EstadoVoz.listo, mensajeSinVoz);
        } else {
          unawaited(_interpretar(version));
        }
      },
      alTerminar: () {
        if (!_escuchando(version)) return;
        // Dejó de escuchar: el texto final debe llegar enseguida.
        if (_texto.trim().isEmpty) {
          _cambiar(EstadoVoz.listo, mensajeSinVoz);
        } else {
          _vigilar(version, espera);
        }
      },
    );
  }

  /// La persona terminó de hablar y no quiere esperar el silencio.
  Future<void> terminar() async {
    if (_estado != EstadoVoz.escuchando) return;
    _vigilar(_version, espera);
    await _reconocedor.detener();
  }

  Future<void> _interpretar(int version) async {
    final frase = _texto.trim();
    if (frase.length < 2) return _cambiar(EstadoVoz.listo, mensajeSinVoz);
    _cambiar(EstadoVoz.interpretando);
    try {
      final propuesta = await _api
          .interpretar(
            frase.length <= _longitudMaxima
                ? frase
                : frase.substring(0, _longitudMaxima),
            hoy: _reloj(),
          )
          .timeout(espera);
      if (!_vigente(version)) return;
      _propuesta = propuesta;
      final sinMonto = propuesta.sinMonto;
      if (sinMonto != null) {
        // CU10 4a: se puede repetir la frase o escribir lo que falta.
        _cambiar(EstadoVoz.listo, '${sinMonto.mensaje}.');
      } else {
        _cambiar(EstadoVoz.propuesta);
      }
    } on TimeoutException {
      if (_vigente(version)) _cambiar(EstadoVoz.escribir);
    } on ApiException catch (error) {
      if (!_vigente(version)) return;
      if (error.sinRespuesta || error.estado! >= 500) {
        _cambiar(EstadoVoz.escribir);
      } else {
        _cambiar(EstadoVoz.listo, error.mensaje);
      }
    }
  }

  /// Reemplaza los datos de la propuesta; sigue sin guardarse (CU10 5a).
  void corregir(MovimientoDatos datos) {
    final propuesta = _propuesta;
    if (_estado != EstadoVoz.propuesta || propuesta == null) return;
    _propuesta = propuesta.corregida(datos);
    _mensaje = null;
    _notificar();
  }

  /// Guarda la propuesta. Devuelve nulo si no se pudo; [mensaje] explica.
  Future<Movimiento?> confirmar() async {
    final propuesta = _propuesta;
    if (_guardando || _estado != EstadoVoz.propuesta || propuesta == null) {
      return null;
    }
    final datos = propuesta.puedeConfirmar ? propuesta.borrador.datos : null;
    if (datos == null) return null;
    _guardando = true;
    _mensaje = null;
    _notificar();
    try {
      return await alGuardar(datos);
    } on ApiException catch (error) {
      _mensaje = error.mensaje;
      return null;
    } finally {
      _guardando = false;
      _notificar();
    }
  }

  void _vigilar(int version, Duration tiempo) {
    _vigilante?.cancel();
    _vigilante = Timer(tiempo, () {
      if (!_escuchando(version)) return;
      _cambiar(EstadoVoz.escribir);
      unawaited(_reconocedor.cancelar());
    });
  }

  bool _vigente(int version) => !_liberado && version == _version;
  bool _escuchando(int version) =>
      _vigente(version) && _estado == EstadoVoz.escuchando;

  void _cambiar(EstadoVoz estado, [String? mensaje]) {
    if (estado != EstadoVoz.escuchando) _vigilante?.cancel();
    _estado = estado;
    _mensaje = mensaje;
    _notificar();
  }

  void _notificar() {
    if (!_liberado) notifyListeners();
  }

  @override
  void dispose() {
    _liberado = true;
    _vigilante?.cancel();
    if (_estado == EstadoVoz.escuchando) unawaited(_reconocedor.cancelar());
    super.dispose();
  }
}
