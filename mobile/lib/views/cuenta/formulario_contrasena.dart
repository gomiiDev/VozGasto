import 'package:material_ui/material_ui.dart';

import '../../controllers/sesion_controller.dart';
import '../../services/api_exception.dart';
import '../../utils/validadores.dart';
import '../comun/mensaje_banner.dart';

/// Cambio de contraseña. Al terminar, el servidor revoca todas las sesiones y
/// la app vuelve a la pantalla de ingreso.
class FormularioContrasena extends StatefulWidget {
  const FormularioContrasena({super.key, required this.sesion});

  final SesionController sesion;

  @override
  State<FormularioContrasena> createState() => _FormularioContrasenaState();
}

class _FormularioContrasenaState extends State<FormularioContrasena> {
  final _formulario = GlobalKey<FormState>();
  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  final _confirmacion = TextEditingController();
  bool _ocupado = false;
  bool _visible = false;
  String? _error;

  @override
  void dispose() {
    _actual.dispose();
    _nueva.dispose();
    _confirmacion.dispose();
    super.dispose();
  }

  String? _validarNueva(String? valor) {
    final error = Validadores.contrasenaNueva(valor);
    if (error != null) return error;
    return valor == _actual.text
        ? 'La nueva contraseña debe ser diferente.'
        : null;
  }

  Future<void> _cambiar() async {
    if (_ocupado || !_formulario.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _ocupado = true;
      _error = null;
    });
    try {
      await widget.sesion.cambiarContrasena(
        actual: _actual.text,
        nueva: _nueva.text,
      );
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.mensaje);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _formulario,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _campo(
          controlador: _actual,
          etiqueta: 'Contraseña actual',
          validador: Validadores.contrasenaRequerida,
          pistas: const [AutofillHints.password],
        ),
        const SizedBox(height: 12),
        _campo(
          controlador: _nueva,
          etiqueta: 'Nueva contraseña',
          ayuda: 'Mínimo 8 caracteres.',
          validador: _validarNueva,
          pistas: const [AutofillHints.newPassword],
        ),
        const SizedBox(height: 12),
        _campo(
          controlador: _confirmacion,
          etiqueta: 'Confirmar nueva contraseña',
          validador: Validadores.confirmacion(() => _nueva.text),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => _visible = !_visible),
            icon: Icon(
              _visible
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
            label: Text(
              _visible ? 'Ocultar contraseñas' : 'Mostrar contraseñas',
            ),
          ),
        ),
        const MensajeBanner.info(
          'Por seguridad, se cerrarán todas tus sesiones y volverás a ingresar.',
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          MensajeBanner.error(_error!),
        ],
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _ocupado ? null : _cambiar,
          icon: _ocupado
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.password_outlined),
          label: const Text('Cambiar contraseña'),
        ),
      ],
    ),
  );

  Widget _campo({
    required TextEditingController controlador,
    required String etiqueta,
    required FormFieldValidator<String> validador,
    String? ayuda,
    List<String>? pistas,
  }) => TextFormField(
    controller: controlador,
    enabled: !_ocupado,
    obscureText: !_visible,
    autocorrect: false,
    enableSuggestions: false,
    maxLength: Validadores.longitudMaximaContrasena,
    autofillHints: pistas,
    decoration: InputDecoration(
      labelText: etiqueta,
      helperText: ayuda,
      counterText: '',
      prefixIcon: const Icon(Icons.lock_outline),
    ),
    validator: validador,
  );
}
