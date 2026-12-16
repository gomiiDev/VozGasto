import 'package:material_ui/material_ui.dart';

import '../tema/app_tema.dart';

enum TipoMensaje { error, info, advertencia }

/// Mensaje destacado dentro de un formulario o pantalla.
class MensajeBanner extends StatelessWidget {
  const MensajeBanner.error(this.texto, {super.key}) : tipo = TipoMensaje.error;
  const MensajeBanner.info(this.texto, {super.key}) : tipo = TipoMensaje.info;
  const MensajeBanner.advertencia(this.texto, {super.key})
    : tipo = TipoMensaje.advertencia;

  final String texto;
  final TipoMensaje tipo;

  @override
  Widget build(BuildContext context) {
    final (fondo, color, icono) = switch (tipo) {
      TipoMensaje.error => (
        AppColores.errorFondo,
        AppColores.errorTexto,
        Icons.error_outline,
      ),
      TipoMensaje.info => (
        AppColores.infoFondo,
        AppColores.infoTexto,
        Icons.info_outline,
      ),
      TipoMensaje.advertencia => (
        AppColores.advertenciaFondo,
        AppColores.advertenciaTexto,
        Icons.warning_amber_rounded,
      ),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: fondo,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icono, color: color, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(texto, style: TextStyle(color: color)),
            ),
          ],
        ),
      ),
    );
  }
}
