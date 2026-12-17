import 'package:material_ui/material_ui.dart';

import '../../controllers/categorias_controller.dart';
import '../../controllers/movimientos_controller.dart';
import '../../controllers/resumen_controller.dart';
import '../../controllers/sesion_controller.dart';
import '../../controllers/voz_controller.dart';
import '../../models/movimiento.dart';
import '../../models/propuesta_voz.dart';
import '../../models/usuario.dart';
import '../../services/api_exception.dart';
import '../../services/servicios.dart';
import '../categorias/categoria_formulario.dart';
import '../categorias/categorias_view.dart';
import '../cuenta/cuenta_view.dart';
import '../movimientos/movimiento_detalle.dart';
import '../movimientos/movimiento_formulario_view.dart';
import '../movimientos/movimientos_view.dart';
import '../presupuesto/presupuesto_view.dart';
import '../resumen/resumen_view.dart';
import '../voz/mensaje_guardado.dart';
import '../voz/voz_view.dart';

/// Pestañas de la sesión, en el orden de la barra inferior.
enum Pestana { inicio, movimientos, presupuesto, categorias, cuenta }

/// Contenedor de la sesión autenticada con navegación inferior.
///
/// Es dueño de los controladores de la sesión: nacen al ingresar y se
/// liberan al salir, así nunca quedan datos de una cuenta a la vista de otra.
class InicioView extends StatefulWidget {
  const InicioView({super.key, required this.sesion, required this.servicios});

  final SesionController sesion;
  final Servicios servicios;

  @override
  State<InicioView> createState() => _InicioViewState();
}

class _InicioViewState extends State<InicioView> {
  late final _categorias = CategoriasController(widget.servicios.categorias);
  late final _resumen = ResumenController(
    widget.servicios.presupuesto,
    widget.servicios.movimientos,
  );
  // Cada cambio en un movimiento recalcula los saldos (CU15).
  late final _movimientos = MovimientosController(
    widget.servicios.movimientos,
    alCambiar: _resumen.cargar,
  );
  Pestana _pestana = Pestana.inicio;

  @override
  void initState() {
    super.initState();
    _categorias.cargar();
    _resumen.cargar();
    _movimientos.cargar();
  }

  @override
  void dispose() {
    _categorias.dispose();
    _resumen.dispose();
    _movimientos.dispose();
    super.dispose();
  }

  Usuario? get _usuario => widget.sesion.usuario;

  bool get _puedeRegistrar =>
      _usuario?.puede(Permisos.movimientosEscribir) ?? false;

  void _ir(Pestana pestana) {
    // Dar de baja una categoría pasa sus gastos a «Otros» y retira su
    // límite (RN4, RN8): al salir de Categorías se recargan los saldos.
    if (_pestana == Pestana.categorias && pestana != Pestana.categorias) {
      _resumen.cargar();
      _movimientos.cargar();
    }
    setState(() => _pestana = pestana);
  }

  void _avisar(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _nuevaCategoria() async {
    final mensaje = await mostrarFormularioCategoria(context, _categorias);
    if (mensaje != null) _avisar(mensaje);
  }

  Future<void> _registrar([
    TipoMovimiento tipo = TipoMovimiento.gasto,
    MovimientoBorrador? borrador,
  ]) async {
    final guardado = await abrirFormularioMovimiento(
      context,
      categorias: _categorias.activas,
      tipo: tipo,
      borrador: borrador,
      alGuardar: _movimientos.registrar,
    );
    if (guardado) _avisar('Movimiento registrado.');
  }

  Future<void> _abrirMovimiento(Movimiento movimiento) async {
    final accion = await mostrarDetalleMovimiento(
      context,
      movimiento,
      puedeEditar: _puedeRegistrar,
    );
    if (!mounted) return;
    switch (accion) {
      case AccionMovimiento.editar:
        final guardado = await abrirFormularioMovimiento(
          context,
          categorias: _categorias.activas,
          movimiento: movimiento,
          alGuardar: (datos) => _movimientos.editar(movimiento, datos),
        );
        if (guardado) _avisar('Cambios guardados.');
      case AccionMovimiento.eliminar:
        try {
          await _movimientos.eliminar(movimiento);
          _avisar('Movimiento eliminado.');
        } on ApiException catch (error) {
          _avisar(error.mensaje);
        }
      case null:
        break;
    }
  }

  Future<void> _dictar() async {
    final salida = await abrirRegistroPorVoz(
      context,
      controller: VozController(
        widget.servicios.reconocedor,
        widget.servicios.voz,
        alGuardar: _movimientos.registrar,
      ),
      categorias: _categorias.activas,
    );
    if (!mounted) return;
    switch (salida) {
      case VozGuardada(:final movimiento):
        await _resumen.cargar();
        _avisar(
          mensajeGuardado(
            movimiento,
            _resumen.error == null ? _resumen.resumen : null,
          ),
        );
      case VozAEscribir(:final borrador):
        await _registrar(TipoMovimiento.gasto, borrador);
      case null:
        break;
    }
  }

  Widget? _botonFlotante(bool puedeEscribirCategorias) => switch (_pestana) {
    Pestana.inicio ||
    Pestana.movimientos when _puedeRegistrar => FloatingActionButton.extended(
      heroTag: 'dictar',
      onPressed: _dictar,
      icon: const Icon(Icons.mic_rounded),
      label: const Text('Dictar'),
    ),
    Pestana.categorias when puedeEscribirCategorias =>
      FloatingActionButton.extended(
        heroTag: 'nueva-categoria',
        onPressed: _nuevaCategoria,
        icon: const Icon(Icons.add),
        label: const Text('Nueva categoría'),
      ),
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final usuario = _usuario;
    if (usuario == null) return const SizedBox.shrink();
    final puedeEscribir = usuario.puede(Permisos.categoriasEscribir);
    return Scaffold(
      appBar: AppBar(
        title: Text(_pestana == Pestana.cuenta ? 'Mi cuenta' : 'Voz Gasto'),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListenableBuilder(
              // Los formularios y filtros usan la lista de categorías.
              listenable: _categorias,
              builder: (context, _) => IndexedStack(
                index: _pestana.index,
                children: [
                  ResumenView(
                    controller: _resumen,
                    nombreUsuario: usuario.nombre,
                    alDictar: _puedeRegistrar ? _dictar : null,
                    alRegistrar: _puedeRegistrar ? _registrar : null,
                    alTocarMovimiento: _abrirMovimiento,
                    alVerMovimientos: () => _ir(Pestana.movimientos),
                    alVerPresupuesto: () => _ir(Pestana.presupuesto),
                  ),
                  MovimientosView(
                    controller: _movimientos,
                    categorias: _categorias.todas,
                    alRegistrar: _puedeRegistrar ? _registrar : null,
                    alTocar: _abrirMovimiento,
                  ),
                  PresupuestoView(
                    controller: _resumen,
                    categorias: _categorias.activas,
                    puedeEditar: usuario.puede(Permisos.presupuestoEscribir),
                  ),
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
      ),
      floatingActionButton: _botonFlotante(puedeEscribir),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _pestana.index,
        onDestinationSelected: (indice) => _ir(Pestana.values[indice]),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Historial',
          ),
          NavigationDestination(
            icon: Icon(Icons.savings_outlined),
            selectedIcon: Icon(Icons.savings),
            label: 'Presupuesto',
          ),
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
