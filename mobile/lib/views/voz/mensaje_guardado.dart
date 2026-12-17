import '../../models/movimiento.dart';
import '../../models/presupuesto.dart';
import '../../utils/formato.dart';

/// Aviso después de guardar un movimiento dictado: el saldo total y el de su
/// categoría (CU10, paso 6). Sin [resumen] solo confirma que se guardó.
String mensajeGuardado(Movimiento movimiento, ResumenMes? resumen) {
  final guardado = '${movimiento.tipo.etiqueta} registrado';
  final fecha = movimiento.fecha;
  if (resumen == null) return '$guardado.';
  if (resumen.anio != fecha.year || resumen.mes != fecha.month) {
    // «Ayer» puede ser del mes anterior: se imputa al mes de su fecha (RN2).
    return '$guardado en ${nombreMes(fecha.month)}.';
  }
  final saldo = resumen.disponible;
  final total = saldo < 0
      ? 'Tienes un déficit de ${formatearDinero(-saldo)}' // RN7
      : 'Te quedan ${formatearDinero(saldo)}';
  final categoria = resumen.categorias
      .where((c) => c.categoriaId == movimiento.categoriaId)
      .firstOrNull;
  final disponible = categoria?.disponible;
  if (disponible == null) return '$guardado. $total.';
  return disponible < 0
      ? '$guardado. $total. Te pasaste por ${formatearDinero(-disponible)} en '
            '${categoria!.categoria}.'
      : '$guardado. $total; en ${categoria!.categoria}, '
            '${formatearDinero(disponible)}.';
}
