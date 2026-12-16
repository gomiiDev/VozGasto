import 'package:material_ui/material_ui.dart';

import '../../controllers/categorias_controller.dart';
import '../../models/categoria.dart';
import '../../services/api_exception.dart';
import '../../utils/validadores.dart';
import '../comun/mensaje_banner.dart';

/// Abre el formulario para crear (sin [categoria]) o renombrar una categoría.
/// Devuelve el mensaje de éxito o null si se canceló.
Future<String?> mostrarFormularioCategoria(
  BuildContext context,
  CategoriasController controller, {
  Categoria? categoria,
}) => showDialog<String>(
  context: context,
  builder: (_) =>
      _CategoriaFormulario(controller: controller, categoria: categoria),
);

class _CategoriaFormulario extends StatefulWidget {
  const _CategoriaFormulario({required this.controller, this.categoria});

  final CategoriasController controller;
  final Categoria? categoria;

  @override
  State<_CategoriaFormulario> createState() => _CategoriaFormularioState();
}

class _CategoriaFormularioState extends State<_CategoriaFormulario> {
  final _formulario = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: widget.categoria?.nombre);
  bool _ocupado = false;
  String? _error;

  bool get _esNueva => widget.categoria == null;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_ocupado || !_formulario.currentState!.validate()) return;
    setState(() {
      _ocupado = true;
      _error = null;
    });
    try {
      final categoria = widget.categoria;
      final String mensaje;
      if (categoria == null) {
        final creada = await widget.controller.crear(_nombre.text);
        mensaje = 'Categoría «${creada.nombre}» creada.';
      } else {
        final renombrada = await widget.controller.renombrar(
          categoria,
          _nombre.text,
        );
        mensaje = 'Ahora se llama «${renombrada.nombre}».';
      }
      if (mounted) Navigator.pop(context, mensaje);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.mensaje);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_ocupado,
    child: AlertDialog(
      title: Text(_esNueva ? 'Nueva categoría' : 'Cambiar nombre'),
      content: Form(
        key: _formulario,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nombre,
              enabled: !_ocupado,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              maxLength: Validadores.longitudMaximaCategoria,
              decoration: const InputDecoration(
                labelText: 'Nombre',
                helperText: 'De 2 a 40 letras. Puedes usar espacios.',
              ),
              validator: Validadores.nombreCategoria,
              onFieldSubmitted: (_) => _guardar(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              MensajeBanner.error(_error!),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _ocupado ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
          onPressed: _ocupado ? null : _guardar,
          child: Text(_ocupado ? 'Guardando…' : 'Guardar'),
        ),
      ],
    ),
  );
}
