import 'package:material_ui/material_ui.dart';

import '../controllers/sesion_controller.dart';
import '../services/servicios.dart';
import 'auth/auth_view.dart';
import 'comun/dialogo_servidor.dart';
import 'comun/pantallas_estado.dart';
import 'inicio/inicio_view.dart';
import 'tema/app_tema.dart';

class VozGastoApp extends StatefulWidget {
  const VozGastoApp({super.key, required this.servicios});

  final Servicios servicios;

  @override
  State<VozGastoApp> createState() => _VozGastoAppState();
}

class _VozGastoAppState extends State<VozGastoApp> {
  final _navegador = GlobalKey<NavigatorState>();
  late final _sesion = SesionController(widget.servicios.auth);
  EstadoSesion? _estadoAnterior;

  @override
  void initState() {
    super.initState();
    _sesion
      ..addListener(_alCambiarSesion)
      ..inicializar();
  }

  /// Si la sesión termina con un diálogo abierto, se cierra para que la
  /// pantalla de ingreso quede visible.
  void _alCambiarSesion() {
    final estado = _sesion.estado;
    if (_estadoAnterior == EstadoSesion.autenticada &&
        estado != EstadoSesion.autenticada) {
      _navegador.currentState?.popUntil((ruta) => ruta.isFirst);
    }
    _estadoAnterior = estado;
  }

  Future<void> _cambiarServidor() async {
    final contexto = _navegador.currentContext;
    if (contexto == null) return;
    if (await mostrarDialogoServidor(contexto, widget.servicios)) {
      await _sesion.inicializar();
    }
  }

  @override
  void dispose() {
    _sesion
      ..removeListener(_alCambiarSesion)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: _navegador,
    title: 'Voz Gasto',
    debugShowCheckedModeBanner: false,
    locale: const Locale('es', 'EC'),
    supportedLocales: const [Locale('es', 'EC'), Locale('es')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: AppTema.claro(),
    home: ListenableBuilder(
      listenable: _sesion,
      builder: (context, _) => switch (_sesion.estado) {
        EstadoSesion.verificando => const PantallaCarga(),
        EstadoSesion.sinConexion => PantallaSinConexion(
          mensaje: _sesion.errorConexion ?? 'Revisa tu conexión.',
          servidor: widget.servicios.servidorActual,
          alReintentar: _sesion.inicializar,
          alUsarOtraCuenta: _sesion.usarOtraCuenta,
          alCambiarServidor: _cambiarServidor,
        ),
        EstadoSesion.anonima => AuthView(
          sesion: _sesion,
          servidor: widget.servicios.servidorActual,
          alCambiarServidor: _cambiarServidor,
        ),
        EstadoSesion.autenticada => InicioView(
          sesion: _sesion,
          categoriasApi: widget.servicios.categorias,
        ),
      },
    ),
  );
}
