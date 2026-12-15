import 'package:material_ui/material_ui.dart';

import '../../models/categoria.dart';
import '../../utils/texto.dart';

/// Ícono representativo de cada categoría predefinida (RF7).
const _iconosPredefinidas = <String, IconData>{
  'alimentacion': Icons.restaurant_outlined,
  'transporte': Icons.directions_bus_outlined,
  'vivienda': Icons.home_outlined,
  'servicios': Icons.bolt_outlined,
  'entretenimiento': Icons.movie_outlined,
  'salud': Icons.favorite_border,
  'educacion': Icons.school_outlined,
  'otros': Icons.category_outlined,
};

/// Ícono a partir del nombre, para pantallas que aún no reciben una
/// [Categoria] completa (movimientos y presupuesto).
IconData iconoPorNombre(String nombre) =>
    _iconosPredefinidas[normalizarTexto(nombre)] ?? Icons.label_outline;

IconData iconoDe(Categoria categoria) {
  if (!categoria.activa) return Icons.archive_outlined;
  if (categoria.predefinida) {
    return _iconosPredefinidas[categoria.clave] ?? Icons.category_outlined;
  }
  return Icons.label_outline;
}
