import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

import '../../controllers/sesion_controller.dart';
import '../../services/api_exception.dart';
import '../../utils/validadores.dart';
import '../comun/boton_principal.dart';
import '../comun/marca.dart';
import '../comun/mensaje_banner.dart';
import '../tema/app_tema.dart';

/// Ingreso y registro de cuentas (visitante).
class AuthView extends StatefulWidget {
  const AuthView({
    super.key,
    required this.sesion,
    required this.servidor,
    required this.alCambiarServidor,
  });

  final SesionController sesion;

  /// Backend en uso; se muestra en compilaciones de prueba (debug).
  final String servidor;
  final VoidCallback alCambiarServidor;

  @override
  State<AuthView> createState() => _AuthViewState();
}

class _AuthViewState extends State<AuthView> {
  // Se renueva al cambiar de modo para limpiar los errores sin borrar lo escrito.
  var _formulario = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();
  final _confirmacion = TextEditingController();

  bool _registro = false;
  bool _ocupado = false;
  bool _verContrasena = false;
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _contrasena.dispose();
    _confirmacion.dispose();
    super.dispose();
  }

  void _cambiarModo(bool registro) {
    if (_ocupado || registro == _registro) return;
    setState(() {
      _registro = registro;
      _error = null;
      _confirmacion.clear();
      _formulario = GlobalKey<FormState>();
    });
  }

  Future<void> _enviar() async {
    if (_ocupado || !_formulario.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _ocupado = true;
      _error = null;
    });
    widget.sesion.descartarAviso();
    try {
      if (_registro) {
        await widget.sesion.registrar(
          nombre: _nombre.text,
          correo: _correo.text,
          contrasena: _contrasena.text,
        );
      } else {
        await widget.sesion.ingresar(
          correo: _correo.text,
          contrasena: _contrasena.text,
        );
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.mensaje);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColores.tinta,
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Marca(),
                const SizedBox(height: 12),
                const Text(
                  'Tu dinero, mejor organizado.',
                  style: TextStyle(
                    color: AppColores.textoSobreTinta,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 28),
                _tarjetaFormulario(),
                const SizedBox(height: 20),
                const _NotaPrivacidad(),
                if (kDebugMode) ...[
                  const SizedBox(height: 8),
                  _EnlaceServidor(
                    servidor: widget.servidor,
                    alCambiar: _ocupado ? null : widget.alCambiarServidor,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _tarjetaFormulario() => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: AppColores.fondo,
      borderRadius: BorderRadius.circular(24),
    ),
    child: AutofillGroup(
      child: Form(
        key: _formulario,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Ingresar')),
                ButtonSegment(value: true, label: Text('Crear cuenta')),
              ],
              selected: {_registro},
              showSelectedIcon: false,
              onSelectionChanged: (seleccion) => _cambiarModo(seleccion.first),
            ),
            const SizedBox(height: 22),
            Text(
              _registro ? 'Crea tu cuenta' : 'Bienvenido de nuevo',
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w800,
                color: AppColores.tinta,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _registro
                  ? 'Un espacio personal para organizar tus finanzas.'
                  : 'Ingresa a tu espacio personal.',
              style: const TextStyle(color: AppColores.tintaSuave),
            ),
            if (widget.sesion.aviso != null) ...[
              const SizedBox(height: 16),
              MensajeBanner.info(widget.sesion.aviso!),
            ],
            const SizedBox(height: 20),
            ..._campos(),
            if (_error != null) ...[
              const SizedBox(height: 14),
              MensajeBanner.error(_error!),
            ],
            const SizedBox(height: 20),
            BotonPrincipal(
              texto: _registro ? 'Crear cuenta' : 'Iniciar sesión',
              cargando: _ocupado,
              alPresionar: _enviar,
            ),
          ],
        ),
      ),
    ),
  );

  List<Widget> _campos() => [
    if (_registro) ...[
      TextFormField(
        controller: _nombre,
        enabled: !_ocupado,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.name],
        maxLength: Validadores.longitudMaximaNombre,
        decoration: const InputDecoration(
          labelText: 'Nombre',
          prefixIcon: Icon(Icons.person_outline),
          counterText: '',
        ),
        validator: Validadores.nombrePersona,
      ),
      const SizedBox(height: 14),
    ],
    TextFormField(
      controller: _correo,
      enabled: !_ocupado,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.email],
      autocorrect: false,
      enableSuggestions: false,
      decoration: const InputDecoration(
        labelText: 'Correo electrónico',
        prefixIcon: Icon(Icons.alternate_email),
      ),
      validator: Validadores.correo,
    ),
    const SizedBox(height: 14),
    TextFormField(
      controller: _contrasena,
      enabled: !_ocupado,
      obscureText: !_verContrasena,
      autocorrect: false,
      enableSuggestions: false,
      maxLength: Validadores.longitudMaximaContrasena,
      textInputAction: _registro ? TextInputAction.next : TextInputAction.done,
      autofillHints: [
        _registro ? AutofillHints.newPassword : AutofillHints.password,
      ],
      decoration: InputDecoration(
        labelText: 'Contraseña',
        helperText: _registro ? 'Mínimo 8 caracteres.' : null,
        prefixIcon: const Icon(Icons.lock_outline),
        counterText: '',
        suffixIcon: IconButton(
          tooltip: _verContrasena ? 'Ocultar contraseña' : 'Mostrar contraseña',
          onPressed: () => setState(() => _verContrasena = !_verContrasena),
          icon: Icon(
            _verContrasena
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
          ),
        ),
      ),
      validator: _registro
          ? Validadores.contrasenaNueva
          : Validadores.contrasenaRequerida,
      onFieldSubmitted: (_) {
        if (!_registro) _enviar();
      },
    ),
    if (_registro) ...[
      const SizedBox(height: 14),
      TextFormField(
        controller: _confirmacion,
        enabled: !_ocupado,
        obscureText: !_verContrasena,
        autocorrect: false,
        enableSuggestions: false,
        textInputAction: TextInputAction.done,
        decoration: const InputDecoration(
          labelText: 'Confirmar contraseña',
          prefixIcon: Icon(Icons.lock_reset_outlined),
        ),
        validator: Validadores.confirmacion(() => _contrasena.text),
        onFieldSubmitted: (_) => _enviar(),
      ),
    ],
  ];
}

class _EnlaceServidor extends StatelessWidget {
  const _EnlaceServidor({required this.servidor, required this.alCambiar});

  final String servidor;
  final VoidCallback? alCambiar;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    style: TextButton.styleFrom(
      foregroundColor: AppColores.textoSobreTinta,
      padding: EdgeInsets.zero,
    ),
    onPressed: alCambiar,
    icon: const Icon(Icons.dns_outlined, size: 16),
    label: Text(
      'Servidor: $servidor · Cambiar',
      style: const TextStyle(fontSize: 12),
    ),
  );
}

class _NotaPrivacidad extends StatelessWidget {
  const _NotaPrivacidad();

  @override
  Widget build(BuildContext context) => const Row(
    children: [
      Icon(
        Icons.verified_user_outlined,
        size: 18,
        color: AppColores.textoSobreTinta,
      ),
      SizedBox(width: 8),
      Expanded(
        child: Text(
          'Tu información es privada: solo tú puedes ver y gestionar tus datos.',
          style: TextStyle(color: AppColores.textoSobreTinta, fontSize: 12),
        ),
      ),
    ],
  );
}
