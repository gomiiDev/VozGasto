import 'package:material_ui/material_ui.dart';

import '../../controllers/categorias_controller.dart';
import '../../models/categoria.dart';
import '../../services/api_exception.dart';
import '../comun/estado_vacio.dart';
import '../comun/mensaje_banner.dart';
import '../tema/app_tema.dart';
import 'categoria_formulario.dart';
import 'categoria_tile.dart';

/// Pantalla inicial autenticada: categorías predefinidas y personales (CU05).
class CategoriasView extends StatefulWidget {
  const CategoriasView({
    super.key,
    required this.controller,
    required this.nombreUsuario,
    required this.puedeEscribir,
  });

  final CategoriasController controller;
  final String nombreUsuario;
  final bool puedeEscribir;

  @override
  State<CategoriasView> createState() => _CategoriasViewState();
}

class _CategoriasViewState extends State<CategoriasView> {
  late final _busqueda = TextEditingController(
    text: widget.controller.busqueda,
  );

  CategoriasController get _controller => widget.controller;

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  void _avisar(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _elegir(Categoria categoria, AccionCategoria accion) async {
    switch (accion) {
      case AccionCategoria.renombrar:
        final mensaje = await mostrarFormularioCategoria(
          context,
          _controller,
          categoria: categoria,
        );
        if (mensaje != null) _avisar(mensaje);
      case AccionCategoria.darDeBaja:
        await _darDeBaja(categoria);
    }
  }

  Future<void> _darDeBaja(Categoria categoria) async {
    final confirmada = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        icon: const Icon(Icons.archive_outlined),
        title: const Text('¿Dar de baja esta categoría?'),
        content: Text(
          '«${categoria.nombre}» pasará a Eliminadas y ya no podrás usarla. '
          'Su registro se conserva.',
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
            child: const Text('Dar de baja'),
          ),
        ],
      ),
    );
    if (confirmada != true) return;
    try {
      await _controller.darDeBaja(categoria);
      _avisar('«${categoria.nombre}» se dio de baja.');
    } on ApiException catch (error) {
      _avisar(error.mensaje);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final visibles = _controller.visibles;
      return RefreshIndicator(
        onRefresh: _controller.cargar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
          children: [
            Text(
              'Hola, ${widget.nombreUsuario}',
              style: const TextStyle(
                color: AppColores.acento,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Mis categorías',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: AppColores.tinta,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Organiza tus gastos a tu manera.',
              style: TextStyle(color: AppColores.tintaSuave),
            ),
            const SizedBox(height: 20),
            _Resumen(controller: _controller),
            const SizedBox(height: 20),
            _campoBusqueda(),
            const SizedBox(height: 12),
            _filtros(),
            const SizedBox(height: 12),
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
            if (_controller.cargadaAlgunaVez && visibles.isEmpty)
              _estadoVacio(),
            for (final categoria in visibles)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: CategoriaTile(
                  key: ValueKey(categoria.id),
                  categoria: categoria,
                  puedeEditar: widget.puedeEscribir,
                  alElegir: (accion) => _elegir(categoria, accion),
                ),
              ),
          ],
        ),
      );
    },
  );

  Widget _campoBusqueda() => TextField(
    controller: _busqueda,
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(
      hintText: 'Buscar una categoría',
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
  );

  Widget _filtros() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final filtro in FiltroCategoria.values)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filtro.etiqueta),
              selected: _controller.filtro == filtro,
              onSelected: (_) => _controller.cambiarFiltro(filtro),
            ),
          ),
      ],
    ),
  );

  Widget _estadoVacio() {
    if (_controller.busqueda.isNotEmpty) {
      return const EstadoVacio(
        icono: Icons.search_off_rounded,
        titulo: 'No encontramos esa categoría',
        descripcion: 'Prueba con otro nombre o cambia el filtro.',
      );
    }
    return switch (_controller.filtro) {
      FiltroCategoria.personales => EstadoVacio(
        icono: Icons.new_label_outlined,
        titulo: 'Aún no tienes categorías personales',
        descripcion: widget.puedeEscribir
            ? 'Crea la primera con «Nueva categoría».'
            : null,
      ),
      FiltroCategoria.eliminadas => const EstadoVacio(
        icono: Icons.inventory_2_outlined,
        titulo: 'No hay categorías eliminadas',
      ),
      _ => const EstadoVacio(
        icono: Icons.folder_open_rounded,
        titulo: 'No hay categorías en esta vista',
      ),
    };
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen({required this.controller});

  final CategoriasController controller;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [AppColores.tinta, Color(0xFF1F4252)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        _Dato(valor: controller.personalesActivas, etiqueta: 'Personales'),
        const _Separador(),
        _Dato(valor: controller.predefinidas, etiqueta: 'Predefinidas'),
        const _Separador(),
        _Dato(valor: controller.eliminadas, etiqueta: 'Eliminadas'),
      ],
    ),
  );
}

class _Dato extends StatelessWidget {
  const _Dato({required this.valor, required this.etiqueta});

  final int valor;
  final String etiqueta;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      label: '$valor $etiqueta',
      excludeSemantics: true,
      child: Column(
        children: [
          Text(
            '$valor',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            etiqueta,
            style: const TextStyle(color: AppColores.textoSobreTinta),
          ),
        ],
      ),
    ),
  );
}

class _Separador extends StatelessWidget {
  const _Separador();

  @override
  Widget build(BuildContext context) => Container(
    width: 1,
    height: 36,
    color: Colors.white.withValues(alpha: 0.15),
  );
}
