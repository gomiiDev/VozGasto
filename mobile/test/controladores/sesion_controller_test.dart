import 'package:flutter_test/flutter_test.dart';
import 'package:vozgasto/controllers/sesion_controller.dart';
import 'package:vozgasto/services/api_client.dart';
import 'package:vozgasto/services/servicios.dart';

import '../soporte/almacen_en_memoria.dart';
import '../soporte/backend_falso.dart';

void main() {
  late BackendFalso backend;
  late AlmacenEnMemoria almacen;
  late Servicios servicios;
  late SesionController sesion;

  setUp(() {
    backend = BackendFalso()
      ..crearCuenta('ana@example.com', 'ClaveSegura1', nombre: 'Ana');
    almacen = AlmacenEnMemoria();
    servicios = Servicios.desde(
      ApiClient(
        almacen: almacen,
        cliente: backend.cliente,
        baseUrl: 'http://api.local',
      ),
    );
    sesion = SesionController(servicios.auth);
  });

  tearDown(() => sesion.dispose());

  Future<void> ingresar() =>
      sesion.ingresar(correo: ' ana@example.com ', contrasena: 'ClaveSegura1');

  test('sin sesión guardada queda como visitante', () async {
    await sesion.inicializar();
    expect(sesion.estado, EstadoSesion.anonima);
    expect(backend.peticiones, isEmpty);
  });

  test('restaura una sesión guardada y carga el perfil', () async {
    await ingresar();
    final otra = SesionController(servicios.auth);
    addTearDown(otra.dispose);
    await otra.inicializar();
    expect(otra.estado, EstadoSesion.autenticada);
    expect(otra.usuario?.nombre, 'Ana');
  });

  test('sin conexión ofrece reintentar o usar otra cuenta', () async {
    await ingresar();
    backend.sinRed = true;
    await sesion.inicializar();
    expect(sesion.estado, EstadoSesion.sinConexion);
    expect(sesion.errorConexion, isNotNull);

    await sesion.usarOtraCuenta();
    expect(sesion.estado, EstadoSesion.anonima);
    expect(almacen.tokens, isNull);
  });

  test('registrar compacta el nombre y autentica', () async {
    await sesion.registrar(
      nombre: '  Luis   Pérez ',
      correo: 'luis@example.com',
      contrasena: 'ClaveSegura1',
    );
    expect(sesion.estado, EstadoSesion.autenticada);
    expect(sesion.usuario?.nombre, 'Luis Pérez');
  });

  test('cambiar la contraseña cierra la sesión con un aviso', () async {
    await ingresar();
    await sesion.cambiarContrasena(
      actual: 'ClaveSegura1',
      nueva: 'NuevaClave12',
    );
    expect(sesion.estado, EstadoSesion.anonima);
    expect(sesion.aviso, SesionController.avisoContrasenaCambiada);
    expect(almacen.tokens, isNull);
  });

  test(
    'si el servidor revoca la sesión se vuelve al ingreso con aviso',
    () async {
      await ingresar();
      backend.revocarSesiones();
      await expectLater(servicios.categorias.listar(), throwsException);
      expect(sesion.estado, EstadoSesion.anonima);
      expect(sesion.aviso, SesionController.avisoSesionTerminada);
    },
  );

  test('cerrar sesión siempre termina aunque no haya red', () async {
    await ingresar();
    backend.sinRed = true;
    await sesion.cerrarSesion();
    expect(sesion.estado, EstadoSesion.anonima);
    expect(sesion.usuario, isNull);
    expect(sesion.aviso, isNull);
  });
}
