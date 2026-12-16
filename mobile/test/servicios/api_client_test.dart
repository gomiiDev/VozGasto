import 'package:flutter_test/flutter_test.dart';
import 'package:vozgasto/services/api_client.dart';
import 'package:vozgasto/services/api_exception.dart';
import 'package:vozgasto/services/servicios.dart';

import '../soporte/almacen_en_memoria.dart';
import '../soporte/backend_falso.dart';

void main() {
  late BackendFalso backend;
  late AlmacenEnMemoria almacen;
  late DateTime ahora;
  late ApiClient api;
  late Servicios servicios;

  setUp(() async {
    backend = BackendFalso()..crearCuenta('ana@example.com', 'ClaveSegura1');
    almacen = AlmacenEnMemoria();
    ahora = DateTime(2026, 12, 8, 10);
    api = ApiClient(
      almacen: almacen,
      cliente: backend.cliente,
      baseUrl: 'http://api.local/',
      reloj: () => ahora,
    );
    servicios = Servicios.desde(api);
    await servicios.auth.ingresar(
      correo: 'ana@example.com',
      contrasena: 'ClaveSegura1',
    );
  });

  test('guarda la sesión y adjunta el access token', () async {
    expect(almacen.tokens, isNotNull);
    final categorias = await servicios.categorias.listar();
    expect(categorias, hasLength(8));
    expect(backend.renovaciones, 0);
  });

  test(
    'peticiones simultáneas rechazadas renuevan los tokens una sola vez',
    () async {
      backend.caducarAccessTokens();
      final resultados = await Future.wait([
        servicios.categorias.listar(),
        servicios.auth.perfil(),
        servicios.categorias.listar(),
      ]);
      expect(resultados, hasLength(3));
      expect(backend.renovaciones, 1);
    },
  );

  test('renueva antes de enviar si el access token está por caducar', () async {
    ahora = ahora.add(const Duration(minutes: 15));
    await servicios.categorias.listar();
    expect(backend.renovaciones, 1);
    expect(backend.peticiones.last, 'GET /api/categorias');
    expect(backend.peticiones, isNot(contains('POST /api/auth/logout')));
  });

  test('si el servidor revocó la sesión, la borra y avisa una vez', () async {
    var avisos = 0;
    api.alExpirarSesion = () => avisos++;
    backend.revocarSesiones();
    await expectLater(
      servicios.categorias.listar(),
      throwsA(
        isA<ApiException>().having((e) => e.noAutorizado, 'noAutorizado', true),
      ),
    );
    expect(almacen.tokens, isNull);
    expect(api.tieneSesion, isFalse);
    expect(avisos, 1);
  });

  test(
    'contraseña actual incorrecta no se confunde con token caducado',
    () async {
      await expectLater(
        servicios.auth.cambiarContrasena(
          actual: 'Equivocada1',
          nueva: 'NuevaClave12',
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.mensaje,
            'mensaje',
            'La contraseña actual es incorrecta',
          ),
        ),
      );
      expect(backend.renovaciones, 0);
      expect(api.tieneSesion, isTrue);
    },
  );

  test('sin red informa un mensaje claro sin código HTTP', () async {
    backend.sinRed = true;
    await expectLater(
      servicios.categorias.listar(),
      throwsA(
        isA<ApiException>().having((e) => e.sinRespuesta, 'sinRespuesta', true),
      ),
    );
    expect(api.tieneSesion, isTrue);
  });

  test('un error 500 no expone detalles internos', () async {
    backend.errorInterno = true;
    await expectLater(
      servicios.categorias.listar(),
      throwsA(
        isA<ApiException>()
            .having((e) => e.estado, 'estado', 500)
            .having(
              (e) => e.mensaje,
              'mensaje',
              contains('no está disponible'),
            ),
      ),
    );
  });

  test('Problem Details se muestra con el detalle del servidor', () async {
    await expectLater(
      servicios.categorias.crear('Salud'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.mensaje,
          'mensaje',
          'Ya existe esa categoría',
        ),
      ),
    );
  });

  test('cerrar sesión sin red igual borra la sesión del teléfono', () async {
    backend.sinRed = true;
    await servicios.auth.cerrarSesion();
    expect(almacen.tokens, isNull);
  });
}
