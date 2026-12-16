import 'package:material_ui/material_ui.dart';

import '../../models/movimiento.dart';
import '../../utils/formato.dart';
import '../categorias/icono_categoria.dart';
import '../tema/app_tema.dart';

IconData iconoDeMovimiento(Movimiento movimiento) => movimiento.esGasto
    ? iconoPorNombre(movimiento.categoria ?? 'Otros')
    : Icons.south_west_rounded;

class MovimientoTile extends StatelessWidget {
  const MovimientoTile({
    super.key,
    required this.movimiento,
    this.alTocar,
    this.mostrarFecha = true,
  });

  final Movimiento movimiento;
  final VoidCallback? alTocar;

  /// Falso cuando la lista ya agrupa por fecha.
  final bool mostrarFecha;

  @override
  Widget build(BuildContext context) {
    final esGasto = movimiento.esGasto;
    final detalle = [
      if (esGasto)
        movimiento.categoria ?? 'Otros'
      else
        TipoMovimiento.ingreso.etiqueta,
      if (mostrarFecha) fechaRelativa(movimiento.fecha),
    ].join(' · ');
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTema.radio),
        ),
        onTap: alTocar,
        leading: CircleAvatar(
          backgroundColor: esGasto
              ? AppColores.neutroClaro
              : AppColores.mentaClara,
          child: Icon(
            iconoDeMovimiento(movimiento),
            color: esGasto ? AppColores.tinta : AppColores.acento,
          ),
        ),
        title: Text(
          movimiento.titulo,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColores.tinta,
          ),
        ),
        subtitle: Row(
          children: [
            if (movimiento.porVoz) ...[
              const Icon(
                Icons.mic_none_rounded,
                size: 14,
                color: AppColores.tintaSuave,
              ),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                detalle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        trailing: Text(
          formatearDinero(movimiento.montoConSigno, conSigno: true),
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
            color: esGasto ? AppColores.tinta : AppColores.acento,
          ),
        ),
      ),
    );
  }
}
