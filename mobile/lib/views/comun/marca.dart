import 'package:material_ui/material_ui.dart';

import '../tema/app_tema.dart';

/// Logotipo y nombre de la aplicación.
class Marca extends StatelessWidget {
  const Marca({super.key, this.claro = true});

  /// Verdadero cuando se dibuja sobre fondo oscuro.
  final bool claro;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: claro
              ? Colors.white.withValues(alpha: 0.08)
              : AppColores.mentaClara,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(
          Icons.graphic_eq_rounded,
          color: claro ? AppColores.menta : AppColores.acento,
          size: 32,
        ),
      ),
      const SizedBox(width: 12),
      Text(
        'Voz Gasto',
        style: TextStyle(
          color: claro ? Colors.white : AppColores.tinta,
          fontSize: 30,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
      ),
    ],
  );
}
