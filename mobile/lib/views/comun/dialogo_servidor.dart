import 'package:material_ui/material_ui.dart';

import '../../services/servicios.dart';
import '../../utils/validadores.dart';

/// Permite apuntar la app a otro backend sin recompilar (por ejemplo, cuando
/// cambia la IP del computador con Docker). Devuelve verdadero si se cambió.
Future<bool> mostrarDialogoServidor(
  BuildContext context,
  Servicios servicios,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (_) => _DialogoServidor(servicios: servicios),
    ) ??
    false;

class _DialogoServidor extends StatefulWidget {
  const _DialogoServidor({required this.servicios});

  final Servicios servicios;

  @override
  State<_DialogoServidor> createState() => _DialogoServidorState();
}

class _DialogoServidorState extends State<_DialogoServidor> {
  final _formulario = GlobalKey<FormState>();
  late final _url = TextEditingController(
    text: widget.servicios.servidorActual,
  );

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formulario.currentState!.validate()) return;
    await widget.servicios.cambiarServidor(_url.text);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Servidor'),
    content: Form(
      key: _formulario,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Dirección del backend. Con Docker en tu computador usa su IPv4 '
            'de la red Wi-Fi y el puerto 8000.',
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _url,
            autofocus: true,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: const InputDecoration(labelText: 'URL del servidor'),
            validator: Validadores.urlServidor,
            onFieldSubmitted: (_) => _guardar(),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
        onPressed: _guardar,
        child: const Text('Guardar'),
      ),
    ],
  );
}
