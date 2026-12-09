import 'package:material_ui/material_ui.dart';

import '../../controllers/categorias_controller.dart';
import '../../controllers/sesion_controller.dart';
import '../../models/usuario.dart';
import '../../services/categorias_api.dart';
import '../categorias/categoria_formulario.dart';
import '../categorias/categorias_view.dart';
import '../cuenta/cuenta_view.dart';

/// Contenedor de la sesión autenticada con navegación inferior.
///
/// Es dueño del [CategoriasController]: nace al ingresar y se libera al salir.
class InicioView extends StatefulWidget {
  const InicioView({
    super.key,
    required this.sesion,
    required this.categoriasApi,
  });

  final SesionController sesion;
  final CategoriasApi categoriasApi;

  @override
  State<InicioView> createState() => _InicioViewState();
}

class _InicioViewState extends State<InicioView> {
  late final _categorias = CategoriasController(widget.categoriasApi);
  int _pestana = 0;

  @override
  void initState() {
    super.initState();
    _categorias.cargar();
  }

  @override
  void dispose() {
    _categorias.dispose();
    super.dispose();
  }

  Future<void> _nuevaCategoria() async {
    final mensaje = await mostrarFormularioCategoria(context, _categorias);
    if (mensaje == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context) {
    final usuario = widget.sesion.usuario;
    if (usuario == null) return const SizedBox.shrink();
    final puedeEscribir = usuario.puede(Permisos.categoriasEscribir);
    return Scaffold(
      appBar: AppBar(title: Text(_pestana == 0 ? 'Voz Gasto' : 'Mi cuenta')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: IndexedStack(
              index: _pestana,
              children: [
                CategoriasView(
                  controller: _categorias,
                  nombreUsuario: usuario.nombre,
                  puedeEscribir: puedeEscribir,
                ),
                CuentaView(sesion: widget.sesion),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: _pestana == 0 && puedeEscribir
          ? FloatingActionButton.extended(
              onPressed: _nuevaCategoria,
              icon: const Icon(Icons.add),
              label: const Text('Nueva categoría'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _pestana,
        onDestinationSelected: (indice) => setState(() => _pestana = indice),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'Categorías',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_circle_outlined),
            selectedIcon: Icon(Icons.account_circle),
            label: 'Mi cuenta',
          ),
        ],
      ),
    );
  }
}
