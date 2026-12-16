import 'package:material_ui/material_ui.dart';

import '../../controllers/sesion_controller.dart';
import '../../services/api_exception.dart';
import '../../utils/texto.dart';
import '../../utils/validadores.dart';
import '../comun/mensaje_banner.dart';

class FormularioPerfil extends StatefulWidget {
  const FormularioPerfil({super.key, required this.sesion});

  final SesionController sesion;

  @override
  State<FormularioPerfil> createState() => _FormularioPerfilState();
}

class _FormularioPerfilState extends State<FormularioPerfil> {
  final _formulario = GlobalKey<FormState>();
  late final _nombre = TextEditingController(
    text: widget.sesion.usuario?.nombre,
  );
  bool _ocupado = false;
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_ocupado || !_formulario.currentState!.validate()) return;
    final mensajero = ScaffoldMessenger.of(context);
    if (compactarEspacios(_nombre.text) == widget.sesion.usuario?.nombre) {
      mensajero.showSnackBar(
        const SnackBar(content: Text('No hay cambios que guardar.')),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _ocupado = true;
      _error = null;
    });
    try {
      await widget.sesion.actualizarNombre(_nombre.text);
      _nombre.text = widget.sesion.usuario?.nombre ?? _nombre.text;
      mensajero.showSnackBar(
        const SnackBar(content: Text('Nombre actualizado.')),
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
        TextFormField(
          controller: _nombre,
          enabled: !_ocupado,
          textCapitalization: TextCapitalization.words,
          maxLength: Validadores.longitudMaximaNombre,
          decoration: const InputDecoration(
            labelText: 'Nombre',
            prefixIcon: Icon(Icons.person_outline),
          ),
          validator: Validadores.nombrePersona,
          onFieldSubmitted: (_) => _guardar(),
        ),
        if (_error != null) ...[
          MensajeBanner.error(_error!),
          const SizedBox(height: 12),
        ],
        OutlinedButton.icon(
          onPressed: _ocupado ? null : _guardar,
          icon: _ocupado
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_outlined),
          label: const Text('Guardar nombre'),
        ),
      ],
    ),
  );
}
