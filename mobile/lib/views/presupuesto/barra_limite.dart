import 'package:material_ui/material_ui.dart';

import '../../models/presupuesto.dart';
import '../tema/app_tema.dart';

Color colorDeNivel(NivelLimite nivel) => switch (nivel) {
  NivelLimite.normal => AppColores.acento,
  NivelLimite.alerta => AppColores.advertencia,
  NivelLimite.excedido => AppColores.error,
};

/// Barra de avance de un presupuesto o límite. Se llena hasta el 100 %
/// aunque el gasto lo supere.
class BarraLimite extends StatelessWidget {
  const BarraLimite({
    super.key,
    required this.proporcion,
    required this.nivel,
    this.fondo = AppColores.neutroClaro,
    this.alto = 8,
  });

  final double proporcion;
  final NivelLimite nivel;
  final Color fondo;
  final double alto;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(alto),
    child: LinearProgressIndicator(
      value: proporcion.clamp(0, 1).toDouble(),
      minHeight: alto,
      color: colorDeNivel(nivel),
      backgroundColor: fondo,
      // El valor accesible debe estar entre 0 y 100 %: si se supera el
      // límite, el porcentaje real va en la etiqueta.
      semanticsLabel: 'Avance del presupuesto: ${(proporcion * 100).round()} %',
    ),
  );
}
