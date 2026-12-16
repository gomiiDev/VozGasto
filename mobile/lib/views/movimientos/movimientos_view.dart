import 'package:material_ui/material_ui.dart';

import '../../controllers/movimientos_controller.dart';
import '../../models/categoria.dart';
import '../../models/movimiento.dart';
import '../../utils/formato.dart';
import '../categorias/icono_categoria.dart';
import '../comun/encabezado.dart';
import '../comun/estado_vacio.dart';
import '../comun/mensaje_banner.dart';
import '../comun/tarjeta_cifras.dart';
import '../tema/app_tema.dart';
import 'movimiento_tile.dart';

/// Historial de movimientos (CU18) filtrable por mes, tipo y categoría
/// (RF16), agrupado por día.
class MovimientosView extends StatefulWidget {
  const MovimientosView({
    super.key,
    required this.controller,
    required this.categorias,
    required this.alRegistrar,
    required this.alTocar,
  });

  final MovimientosController controller;

  /// Categorías para el filtro (incluye las dadas de baja, que pueden tener
  /// movimientos antiguos).
  final List<Categoria> categorias;
  final VoidCallback? alRegistrar;
  final ValueChanged<Movimiento> alTocar;

  @override
  State<MovimientosView> createState() => _MovimientosViewState();
}

class _MovimientosViewState extends State<MovimientosView> {
  late final _busqueda = TextEditingController(
    text: widget.controller.busqueda,
  );

  MovimientosController get _controller => widget.controller;

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  /// Agrupa por día conservando el orden (del más reciente al más antiguo).
  static List<(DateTime, List<Movimiento>)> _porDia(List<Movimiento> lista) {
    final grupos = <(DateTime, List<Movimiento>)>[];
    for (final m in lista) {
      final dia = DateTime(m.fecha.year, m.fecha.month, m.fecha.day);
      if (grupos.isEmpty || grupos.last.$1 != dia) {
        grupos.add((dia, [m]));
      } else {
        grupos.last.$2.add(m);
      }
    }
    return grupos;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final mes = _controller.mes;
      final visibles = _controller.visibles;
      final categoria = widget.categorias
          .where((c) => c.id == _controller.categoriaId)
          .firstOrNull;
      return RefreshIndicator(
        onRefresh: _controller.cargar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
          children: [
            EncabezadoPantalla(
              antetitulo: 'Historial',
              titulo: 'Movimientos',
              descripcion: 'Todo lo que registraste, mes a mes.',
              accion: widget.alRegistrar == null
                  ? null
                  : IconButton.filledTonal(
                      tooltip: 'Registrar manualmente',
                      onPressed: widget.alRegistrar,
                      icon: const Icon(Icons.edit_note_rounded),
                    ),
            ),
            const SizedBox(height: 16),
            _SelectorMes(
              mes: mes,
              alAnterior: () => _controller.cambiarMes(-1),
              alSiguiente: _controller.esMesActual
                  ? null
                  : () => _controller.cambiarMes(1),
            ),
            const SizedBox(height: 12),
            TarjetaCifras(
              etiqueta: _controller.hayFiltros && _controller.tipo == null
                  ? 'Balance filtrado de ${nombreMes(mes.month)}'
                  : 'Balance de ${nombreMes(mes.month)}',
              valor: formatearDinero(_controller.ingresos - _controller.gastos),
              cifras: [
                Cifra(
                  formatearDinero(_controller.ingresos, conSigno: true),
                  'Ingresos',
                  color: AppColores.menta,
                ),
                Cifra(formatearDinero(-_controller.gastos), 'Gastos'),
              ],
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _busqueda,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Buscar por descripción o fuente',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _controller.busqueda.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpiar búsqueda',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _busqueda.clear();
                          _controller.buscar('');
                        },
                      ),
              ),
              onChanged: _controller.buscar,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final (etiqueta, tipo) in const [
                  ('Todos', null),
                  ('Gastos', TipoMovimiento.gasto),
                  ('Ingresos', TipoMovimiento.ingreso),
                ])
                  ChoiceChip(
                    label: Text(etiqueta),
                    selected: _controller.tipo == tipo,
                    onSelected: (_) => _controller.filtrarPorTipo(tipo),
                  ),
                if (_controller.tipo != TipoMovimiento.ingreso)
                  _FiltroCategoria(
                    categorias: widget.categorias,
                    seleccionada: categoria,
                    alElegir: _controller.filtrarPorCategoria,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (_controller.cargando) const LinearProgressIndicator(),
            if (_controller.error != null) ...[
              const SizedBox(height: 8),
              MensajeBanner.error(_controller.error!),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _controller.cargar,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reintentar'),
                ),
              ),
            ],
            if (_controller.cargadoAlgunaVez && visibles.isEmpty)
              EstadoVacio(
                icono: Icons.receipt_long_outlined,
                titulo: _controller.hayFiltros
                    ? 'No hay movimientos que coincidan'
                    : 'No registraste movimientos en ${nombreMes(mes.month)}',
                descripcion: _controller.hayFiltros
                    ? 'Prueba con otra búsqueda o cambia los filtros.'
                    : 'Registra un ingreso o un gasto para empezar.',
              ),
            for (final (dia, movimientos) in _porDia(visibles)) ...[
              Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 6, left: 4),
                child: Text(
                  fechaRelativa(dia),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColores.tintaSuave,
                  ),
                ),
              ),
              for (final movimiento in movimientos)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: MovimientoTile(
                    key: ValueKey(movimiento.id),
                    movimiento: movimiento,
                    mostrarFecha: false,
                    alTocar: () => widget.alTocar(movimiento),
                  ),
                ),
            ],
          ],
        ),
      );
    },
  );
}

class _SelectorMes extends StatelessWidget {
  const _SelectorMes({
    required this.mes,
    required this.alAnterior,
    required this.alSiguiente,
  });

  final DateTime mes;
  final VoidCallback alAnterior;

  /// Nulo en el mes actual: no hay movimientos futuros (RN1).
  final VoidCallback? alSiguiente;

  @override
  Widget build(BuildContext context) => Card(
    child: Row(
      children: [
        IconButton(
          tooltip: 'Mes anterior',
          onPressed: alAnterior,
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(
          child: Text(
            mesYAnio(mes),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: AppColores.tinta,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Mes siguiente',
          onPressed: alSiguiente,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    ),
  );
}

class _FiltroCategoria extends StatelessWidget {
  const _FiltroCategoria({
    required this.categorias,
    required this.seleccionada,
    required this.alElegir,
  });

  final List<Categoria> categorias;
  final Categoria? seleccionada;
  final ValueChanged<int?> alElegir;

  @override
  Widget build(BuildContext context) => PopupMenuButton<int>(
    tooltip: 'Filtrar por categoría',
    onSelected: (id) => alElegir(id == 0 ? null : id),
    itemBuilder: (_) => [
      const PopupMenuItem(value: 0, child: Text('Todas las categorías')),
      for (final categoria in categorias)
        PopupMenuItem(
          value: categoria.id,
          child: ListTile(
            leading: Icon(iconoDe(categoria)),
            title: Text(categoria.nombre),
            selected: categoria.id == seleccionada?.id,
          ),
        ),
    ],
    child: Chip(
      avatar: Icon(
        seleccionada == null ? Icons.folder_outlined : iconoDe(seleccionada!),
        size: 18,
        color: AppColores.acento,
      ),
      label: Text(seleccionada?.nombre ?? 'Categoría'),
      backgroundColor: seleccionada == null ? null : AppColores.mentaClara,
      deleteIcon: const Icon(Icons.close, size: 18),
      deleteButtonTooltipMessage: 'Quitar filtro',
      onDeleted: seleccionada == null ? null : () => alElegir(null),
    ),
  );
}
