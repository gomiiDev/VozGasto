import 'package:material_ui/material_ui.dart';

import '../../models/movimiento.dart';
import '../../utils/formato.dart';
import '../tema/app_tema.dart';
import 'movimiento_tile.dart';

enum AccionMovimiento { editar, eliminar }

/// Detalle de un movimiento con las opciones de editar (CU08) y eliminar
/// (CU09). Devuelve la acción elegida; eliminar ya viene confirmado (RF6).
Future<AccionMovimiento?> mostrarDetalleMovimiento(
  BuildContext context,
  Movimiento movimiento, {
  bool puedeEditar = true,
}) => showModalBottomSheet<AccionMovimiento>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (_) => _Detalle(movimiento: movimiento, puedeEditar: puedeEditar),
);

class _Detalle extends StatelessWidget {
  const _Detalle({required this.movimiento, required this.puedeEditar});

  final Movimiento movimiento;
  final bool puedeEditar;

  Future<void> _eliminar(BuildContext context) async {
    final confirmada = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        icon: const Icon(Icons.delete_outline),
        title: const Text('¿Eliminar este movimiento?'),
        content: Text(
          '«${movimiento.titulo}» por ${formatearDinero(movimiento.monto)} '
          'saldrá de tu historial y el saldo se recalculará.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(contexto, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColores.error,
              minimumSize: const Size(120, 44),
            ),
            onPressed: () => Navigator.pop(contexto, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmada == true && context.mounted) {
      Navigator.pop(context, AccionMovimiento.eliminar);
    }
  }

  @override
  Widget build(BuildContext context) {
    final esGasto = movimiento.esGasto;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: esGasto
                  ? AppColores.neutroClaro
                  : AppColores.mentaClara,
              child: Icon(
                iconoDeMovimiento(movimiento),
                size: 30,
                color: esGasto ? AppColores.tinta : AppColores.acento,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              formatearDinero(movimiento.montoConSigno, conSigno: true),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: esGasto ? AppColores.tinta : AppColores.acento,
              ),
            ),
            Text(
              movimiento.titulo,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: AppColores.tintaSuave,
              ),
            ),
            const SizedBox(height: 20),
            _Fila(
              icono: Icons.swap_vert_rounded,
              etiqueta: 'Tipo',
              valor: movimiento.tipo.etiqueta,
            ),
            if (esGasto)
              _Fila(
                icono: Icons.folder_outlined,
                etiqueta: 'Categoría',
                valor: movimiento.categoria ?? 'Otros',
              )
            else
              _Fila(
                icono: Icons.account_balance_wallet_outlined,
                etiqueta: 'Fuente',
                valor: movimiento.fuente ?? '—',
              ),
            if (esGasto && movimiento.descripcion != null)
              _Fila(
                icono: Icons.notes_rounded,
                etiqueta: 'Descripción',
                valor: movimiento.descripcion!,
              ),
            _Fila(
              icono: Icons.event_outlined,
              etiqueta: 'Fecha',
              valor: fechaLarga(movimiento.fecha),
            ),
            _Fila(
              icono: movimiento.porVoz
                  ? Icons.mic_none_rounded
                  : Icons.edit_note_rounded,
              etiqueta: 'Registro',
              valor: movimiento.porVoz ? 'Por voz' : 'Manual',
            ),
            if (puedeEditar) ...[
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColores.error,
                        side: const BorderSide(color: AppColores.error),
                      ),
                      onPressed: () => _eliminar(context),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Eliminar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      onPressed: () =>
                          Navigator.pop(context, AccionMovimiento.editar),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Editar'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({
    required this.icono,
    required this.etiqueta,
    required this.valor,
  });

  final IconData icono;
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Icon(icono, size: 20, color: AppColores.tintaSuave),
        const SizedBox(width: 12),
        Text(etiqueta, style: const TextStyle(color: AppColores.tintaSuave)),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            valor,
            textAlign: TextAlign.right,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColores.tinta,
            ),
          ),
        ),
      ],
    ),
  );
}
