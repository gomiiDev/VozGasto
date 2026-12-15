import 'package:material_ui/material_ui.dart';

import '../tema/app_tema.dart';

/// Antetítulo, título grande y descripción con los que abre cada pestaña.
class EncabezadoPantalla extends StatelessWidget {
  const EncabezadoPantalla({
    super.key,
    required this.antetitulo,
    required this.titulo,
    this.descripcion,
    this.accion,
  });

  final String antetitulo;
  final String titulo;
  final String? descripcion;

  /// Botón opcional a la derecha del título.
  final Widget? accion;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              antetitulo,
              style: const TextStyle(
                color: AppColores.acento,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              titulo,
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: AppColores.tinta,
              ),
            ),
            if (descripcion != null) ...[
              const SizedBox(height: 4),
              Text(
                descripcion!,
                style: const TextStyle(color: AppColores.tintaSuave),
              ),
            ],
          ],
        ),
      ),
      if (accion != null) ...[const SizedBox(width: 12), accion!],
    ],
  );
}
