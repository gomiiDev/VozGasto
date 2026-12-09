import 'package:material_ui/material_ui.dart';

import '../../models/categoria.dart';
import '../tema/app_tema.dart';
import 'icono_categoria.dart';

enum AccionCategoria { renombrar, darDeBaja }

class CategoriaTile extends StatelessWidget {
  const CategoriaTile({
    super.key,
    required this.categoria,
    required this.puedeEditar,
    required this.alElegir,
  });

  final Categoria categoria;
  final bool puedeEditar;
  final ValueChanged<AccionCategoria> alElegir;

  @override
  Widget build(BuildContext context) {
    final activa = categoria.activa;
    final editable = puedeEditar && categoria.editable;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTema.radio),
        ),
        onTap: editable ? () => alElegir(AccionCategoria.renombrar) : null,
        leading: CircleAvatar(
          backgroundColor: activa
              ? AppColores.mentaClara
              : AppColores.neutroClaro,
          child: Icon(
            iconoDe(categoria),
            color: activa ? AppColores.acento : Colors.blueGrey,
          ),
        ),
        title: Text(
          categoria.nombre,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: activa ? AppColores.tinta : AppColores.tintaSuave,
            decoration: activa ? null : TextDecoration.lineThrough,
          ),
        ),
        subtitle: Row(
          children: [
            if (categoria.predefinida) ...[
              const Icon(
                Icons.lock_outline,
                size: 14,
                color: AppColores.tintaSuave,
              ),
              const SizedBox(width: 4),
            ],
            Flexible(child: Text(_descripcion)),
          ],
        ),
        trailing: editable
            ? PopupMenuButton<AccionCategoria>(
                tooltip: 'Opciones de ${categoria.nombre}',
                onSelected: alElegir,
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: AccionCategoria.renombrar,
                    child: ListTile(
                      leading: Icon(Icons.edit_outlined),
                      title: Text('Cambiar nombre'),
                    ),
                  ),
                  PopupMenuItem(
                    value: AccionCategoria.darDeBaja,
                    child: ListTile(
                      leading: Icon(Icons.archive_outlined),
                      title: Text('Dar de baja'),
                    ),
                  ),
                ],
              )
            : null,
      ),
    );
  }

  String get _descripcion {
    if (!categoria.activa) return 'Eliminada · registro conservado';
    if (categoria.predefinida) return 'Predefinida · protegida';
    return 'Personal · solo tuya';
  }
}
