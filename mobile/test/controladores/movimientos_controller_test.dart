import 'package:flutter_test/flutter_test.dart';
import 'package:vozgasto/controllers/movimientos_controller.dart';
import 'package:vozgasto/models/movimiento.dart';
import 'package:vozgasto/services/api_client.dart';
import 'package:vozgasto/services/servicios.dart';

import '../soporte/almacen_en_memoria.dart';
import '../soporte/backend_falso.dart';

void main() {
  const correo = 'ana@example.com';
  late BackendFalso backend;
  late Servicios servicios;
  late MovimientosController movimientos;
  final hoy = DateTime.now();

  setUp(() async {
    backend = BackendFalso()
      ..crearCuenta(correo, 'ClaveSegura1')
      ..crearCuenta('otro@example.com', 'ClaveSegura1')
      ..agregarMovimiento(correo, monto: 500, fuente: 'Sueldo')
      ..agregarMovimiento(correo, monto: 40, categoria: 'Alimentación')
      ..agregarMovimiento('otro@example.com', monto: 99, categoria: 'Salud');
    servicios = Servicios.desde(
      ApiClient(
        almacen: AlmacenEnMemoria(),
        cliente: backend.cliente,
        baseUrl: 'http://api.local',
      ),
    );
    await servicios.auth.ingresar(correo: correo, contrasena: 'ClaveSegura1');
    movimientos = MovimientosController(servicios.movimientos);
    await movimientos.cargar();
  });

  tearDown(() {
    movimientos.dispose();
  });

  test('carga solo los movimientos propios del mes (RN6)', () {
    expect(movimientos.visibles, hasLength(2));
    expect(movimientos.ingresos, 500);
    expect(movimientos.gastos, 40);
  });

  test('registrar actualiza la lista y los totales del mes', () async {
    await movimientos.registrar(
      MovimientoDatos(
        tipo: TipoMovimiento.gasto,
        monto: 10,
        fecha: hoy,
        categoriaId: backend.idCategoria('Alimentación'),
      ),
    );

    expect(movimientos.visibles, hasLength(3));
    expect(movimientos.gastos, 50);
  });

  test('editar y eliminar actualizan la lista', () async {
    final gasto = movimientos.visibles.firstWhere((m) => m.esGasto);
    await movimientos.editar(
      gasto,
      MovimientoDatos(
        tipo: TipoMovimiento.gasto,
        monto: 12,
        fecha: gasto.fecha,
        categoriaId: gasto.categoriaId,
      ),
    );
    expect(movimientos.gastos, 12);

    await movimientos.eliminar(
      movimientos.visibles.firstWhere((m) => m.esGasto),
    );
    expect(movimientos.visibles, hasLength(1));
  });

  test('filtra por tipo y no avanza a meses futuros', () async {
    await movimientos.filtrarPorTipo(TipoMovimiento.ingreso);
    expect(movimientos.visibles.single.fuente, 'Sueldo');

    await movimientos.cambiarMes(1);
    expect(movimientos.mes, DateTime(hoy.year, hoy.month));
    await movimientos.cambiarMes(-1);
    expect(movimientos.esMesActual, isFalse);
    expect(movimientos.visibles, isEmpty);
  });

  test('busca por texto sin distinguir tildes', () {
    movimientos.buscar('SUELDO');
    expect(movimientos.visibles.single.fuente, 'Sueldo');
  });

  test(
    'el JSON del gasto no lleva fuente y el del ingreso no lleva categoría',
    () {
      final gasto = MovimientoDatos(
        tipo: TipoMovimiento.gasto,
        monto: 4.5,
        fecha: DateTime(2026, 3, 5),
        categoriaId: 1,
        descripcion: '  ',
      ).toJson();
      expect(gasto, {
        'tipo': 'GASTO',
        'monto': 4.5,
        'fecha': '2026-03-05',
        'categoria_id': 1,
        'origen': 'MANUAL',
      });

      final ingreso = MovimientoDatos(
        tipo: TipoMovimiento.ingreso,
        monto: 450,
        fecha: DateTime(2026, 3, 5),
        categoriaId: 1,
        fuente: ' Sueldo ',
      ).toJson();
      expect(ingreso.containsKey('categoria_id'), isFalse);
      expect(ingreso['fuente'], 'Sueldo');
    },
  );
}
