import 'package:flutter_test/flutter_test.dart';
import 'package:vozgasto/controllers/categorias_controller.dart';
import 'package:vozgasto/services/api_client.dart';
import 'package:vozgasto/services/api_exception.dart';
import 'package:vozgasto/services/servicios.dart';

import '../soporte/almacen_en_memoria.dart';
import '../soporte/backend_falso.dart';

void main() {
  late BackendFalso backend;
  late CategoriasController controller;

  setUp(() async {
    backend = BackendFalso()
      ..crearCuenta('ana@example.com', 'ClaveSegura1')
      ..crearCuenta('otro@example.com', 'ClaveSegura1')
      ..agregarCategoria('ana@example.com', 'Mascotas')
      ..agregarCategoria('otro@example.com', 'Privada De Otro');
    final servicios = Servicios.desde(
      ApiClient(
        almacen: AlmacenEnMemoria(),
        cliente: backend.cliente,
        baseUrl: 'http://api.local',
      ),
    );
    await servicios.auth.ingresar(
      correo: 'ana@example.com',
      contrasena: 'ClaveSegura1',
    );
    controller = CategoriasController(servicios.categorias);
    await controller.cargar();
  });

  tearDown(() => controller.dispose());

  test('carga predefinidas y propias, nunca las de otra cuenta', () {
    expect(controller.predefinidas, 8);
    expect(controller.personalesActivas, 1);
    expect(
      controller.visibles.map((c) => c.nombre),
      isNot(contains('Privada De Otro')),
    );
  });

  test('filtra por tipo y busca sin distinguir tildes ni mayúsculas', () {
    controller.buscar('EDUCACION');
    expect(controller.visibles.single.nombre, 'Educación');

    controller
      ..buscar('')
      ..cambiarFiltro(FiltroCategoria.personales);
    expect(controller.visibles.single.nombre, 'Mascotas');
  });

  test('crear compacta los espacios y agrega la categoría', () async {
    final creada = await controller.crear('  Viajes   largos ');
    expect(creada.nombre, 'Viajes largos');
    expect(controller.personalesActivas, 2);
  });

  test('una categoría duplicada informa el motivo', () async {
    await expectLater(controller.crear('salud'), throwsA(isA<ApiException>()));
    expect(controller.personalesActivas, 1);
  });

  test('renombrar y dar de baja actualizan la lista sin recargarla', () async {
    final mascotas = controller.visibles.firstWhere(
      (c) => c.nombre == 'Mascotas',
    );
    final renombrada = await controller.renombrar(mascotas, 'Mi perro');
    await controller.darDeBaja(renombrada);

    controller.cambiarFiltro(FiltroCategoria.eliminadas);
    expect(controller.visibles.single.nombre, 'Mi perro');
    expect(controller.personalesActivas, 0);
    expect(
      backend.peticiones.where((p) => p == 'GET /api/categorias'),
      hasLength(1),
    );
  });

  test('un fallo al cargar deja el mensaje para reintentar', () async {
    backend.sinRed = true;
    await controller.cargar();
    expect(controller.error, isNotNull);
    expect(controller.cargando, isFalse);
  });
}
