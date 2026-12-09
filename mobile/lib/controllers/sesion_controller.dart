import 'package:flutter/foundation.dart';

import '../models/usuario.dart';
import '../services/api_exception.dart';
import '../services/auth_api.dart';
import '../utils/texto.dart';

enum EstadoSesion { verificando, anonima, autenticada, sinConexion }

/// Estado de la cuenta: quién está autenticado y cómo entra o sale.
///
/// Los métodos de acción propagan [ApiException] para que cada formulario
/// muestre el error junto al campo correspondiente.
class SesionController extends ChangeNotifier {
  SesionController(this._auth) {
    _auth.alExpirarSesion = _alExpirarSesion;
  }

  static const avisoSesionTerminada = 'Tu sesión terminó. Vuelve a ingresar.';
  static const avisoContrasenaCambiada =
      'Contraseña actualizada. Ingresa con tu nueva contraseña.';

  final AuthApi _auth;
  bool _liberado = false;

  EstadoSesion _estado = EstadoSesion.verificando;
  Usuario? _usuario;
  String? _aviso;
  String? _errorConexion;

  EstadoSesion get estado => _estado;
  Usuario? get usuario => _usuario;

  /// Mensaje informativo para la pantalla de ingreso (sesión caducada, etc.).
  String? get aviso => _aviso;

  /// Motivo por el que no se pudo validar la sesión guardada.
  String? get errorConexion => _errorConexion;

  Future<void> inicializar() async {
    _estado = EstadoSesion.verificando;
    _errorConexion = null;
    _notificar();
    try {
      if (await _auth.restaurarSesion()) {
        _usuario = await _auth.perfil();
        _estado = EstadoSesion.autenticada;
      } else {
        _estado = EstadoSesion.anonima;
      }
    } on ApiException catch (error) {
      if (error.noAutorizado) {
        _usuario = null;
        _estado = EstadoSesion.anonima;
      } else {
        _errorConexion = error.mensaje;
        _estado = EstadoSesion.sinConexion;
      }
    }
    _notificar();
  }

  Future<void> ingresar({
    required String correo,
    required String contrasena,
  }) async {
    final usuario = await _auth.ingresar(
      correo: correo.trim(),
      contrasena: contrasena,
    );
    _autenticar(usuario);
  }

  Future<void> registrar({
    required String nombre,
    required String correo,
    required String contrasena,
  }) async {
    final usuario = await _auth.registrar(
      nombre: compactarEspacios(nombre),
      correo: correo.trim(),
      contrasena: contrasena,
    );
    _autenticar(usuario);
  }

  Future<void> actualizarNombre(String nombre) async {
    _usuario = await _auth.actualizarNombre(compactarEspacios(nombre));
    _notificar();
  }

  Future<void> cambiarContrasena({
    required String actual,
    required String nueva,
  }) async {
    await _auth.cambiarContrasena(actual: actual, nueva: nueva);
    _terminar(aviso: avisoContrasenaCambiada);
  }

  Future<void> cerrarSesion() async {
    await _auth.cerrarSesion();
    _terminar();
  }

  /// Desde la pantalla sin conexión: descarta la sesión guardada.
  Future<void> usarOtraCuenta() async {
    await _auth.olvidarSesionLocal();
    _terminar();
  }

  void descartarAviso() {
    if (_aviso == null) return;
    _aviso = null;
    _notificar();
  }

  void _autenticar(Usuario usuario) {
    _usuario = usuario;
    _aviso = null;
    _errorConexion = null;
    _estado = EstadoSesion.autenticada;
    _notificar();
  }

  void _alExpirarSesion() {
    if (_estado == EstadoSesion.anonima) return;
    _terminar(aviso: avisoSesionTerminada);
  }

  void _terminar({String? aviso}) {
    _usuario = null;
    _aviso = aviso;
    _estado = EstadoSesion.anonima;
    _notificar();
  }

  void _notificar() {
    if (!_liberado) notifyListeners();
  }

  @override
  void dispose() {
    _liberado = true;
    _auth.alExpirarSesion = null;
    super.dispose();
  }
}
