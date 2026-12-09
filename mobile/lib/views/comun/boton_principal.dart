import 'package:material_ui/material_ui.dart';

/// Botón principal que muestra un indicador mientras la acción está en curso.
class BotonPrincipal extends StatelessWidget {
  const BotonPrincipal({
    super.key,
    required this.texto,
    required this.alPresionar,
    this.cargando = false,
    this.icono,
  });

  final String texto;
  final VoidCallback? alPresionar;
  final bool cargando;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    final contenido = cargando
        ? const SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: Colors.white,
            ),
          )
        : Text(texto);
    final accion = cargando ? null : alPresionar;
    if (icono == null || cargando) {
      return FilledButton(onPressed: accion, child: contenido);
    }
    return FilledButton.icon(
      onPressed: accion,
      icon: Icon(icono),
      label: contenido,
    );
  }
}
