import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vozgasto/services/servicios.dart';
import 'package:vozgasto/services/servidor_store.dart';
import 'package:vozgasto/views/voz/voz_view.dart';
import 'package:vozgasto/views/vozgasto_app.dart';

import '../soporte/almacen_en_memoria.dart';
import '../soporte/backend_falso.dart';

/// Inicio, historial, presupuesto y voz contra el backend falso.
void main() {
  const correo = 'ana@example.com';
  late BackendFalso backend;

  setUp(() {
    backend = BackendFalso()
      ..crearCuenta(correo, 'ClaveSegura1', nombre: 'Ana');
  });

  Future<void> tocar(WidgetTester tester, Finder objetivo) async {
    await tester.ensureVisible(objetivo);
    await tester.pumpAndSettle();
    await tester.tap(objetivo);
    await tester.pumpAndSettle();
  }

  Future<void> ingresar(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final servicios = Servicios.crear(
      cliente: backend.cliente,
      almacen: AlmacenEnMemoria(),
      servidor: ServidorEnMemoria(),
      baseUrl: 'http://api.local',
    );
    await tester.pumpWidget(VozGastoApp(servicios: servicios));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Correo electrónico'),
      correo,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Contraseña'),
      'ClaveSegura1',
    );
    await tocar(tester, find.widgetWithText(FilledButton, 'Iniciar sesión'));
  }

  Future<void> irA(WidgetTester tester, String pestana) =>
      tocar(tester, find.widgetWithText(NavigationDestination, pestana));

  Future<void> elegir(WidgetTester tester, String opcion) async {
    await tocar(tester, find.byType(DropdownButtonFormField<int>));
    await tocar(tester, find.text(opcion).last);
  }

  testWidgets('inicio muestra el saldo calculado con los ingresos (RN2)', (
    tester,
  ) async {
    backend
      ..agregarMovimiento(correo, monto: 500, fuente: 'Sueldo')
      ..agregarMovimiento(
        correo,
        monto: 125,
        categoria: 'Alimentación',
        descripcion: 'Supermercado',
      );
    await ingresar(tester);

    expect(find.text('Tu mes'), findsOneWidget);
    expect(find.text(r'$375,00'), findsOneWidget);
    expect(find.text(r'de $500,00 de ingresos este mes'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Supermercado'), 300);
    expect(find.text('Supermercado'), findsOneWidget);
  });

  testWidgets('registra un gasto y aparece en inicio', (tester) async {
    await ingresar(tester);
    expect(
      find.text('Aún no registras movimientos este mes', skipOffstage: false),
      findsOneWidget,
    );

    await tocar(tester, find.text('Gasto'));
    expect(find.text('Nuevo gasto'), findsOneWidget);
    await tocar(tester, find.text('Guardar gasto'));
    expect(find.text('Escribe el monto.'), findsOneWidget);
    expect(find.text('Elige una categoría.'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Monto'), '4,50');
    await elegir(tester, 'Alimentación');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Descripción (opcional)'),
      'Almuerzo',
    );
    await tocar(tester, find.text('Guardar gasto'));

    expect(find.text('Movimiento registrado.'), findsOneWidget);
    expect(backend.totalMovimientos, 1);
    await tester.scrollUntilVisible(find.text('Almuerzo'), 300);
    expect(find.text('Almuerzo'), findsOneWidget);
  });

  testWidgets('un ingreso pide su fuente (RF3)', (tester) async {
    await ingresar(tester);
    await tocar(tester, find.text('Ingreso'));

    expect(find.text('Nuevo ingreso'), findsOneWidget);
    expect(find.text('Categoría'), findsNothing);
    await tester.enterText(find.widgetWithText(TextFormField, 'Monto'), '450');
    await tocar(tester, find.text('Guardar ingreso'));
    expect(find.text('Escribe de dónde viene el ingreso.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Fuente'),
      'Beca',
    );
    await tocar(tester, find.text('Guardar ingreso'));
    expect(find.text('Movimiento registrado.'), findsOneWidget);
    expect(find.text(r'$450,00'), findsOneWidget);
  });

  testWidgets('el historial edita y elimina con confirmación (RF5, RF6)', (
    tester,
  ) async {
    backend.agregarMovimiento(
      correo,
      monto: 3,
      categoria: 'Transporte',
      descripcion: 'Taxi',
    );
    await ingresar(tester);
    await irA(tester, 'Historial');

    await tocar(tester, find.text('Taxi'));
    await tocar(tester, find.text('Editar'));
    expect(find.text('Editar gasto'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Monto'), '5');
    await tocar(tester, find.text('Guardar cambios'));
    expect(find.text('Cambios guardados.'), findsOneWidget);
    expect(find.text(r'-$5,00'), findsWidgets);

    await tocar(tester, find.text('Taxi'));
    await tocar(tester, find.text('Eliminar'));
    expect(find.text('¿Eliminar este movimiento?'), findsOneWidget);
    await tocar(tester, find.widgetWithText(FilledButton, 'Eliminar'));

    expect(find.text('Movimiento eliminado.'), findsOneWidget);
    expect(backend.totalMovimientos, 0);
    expect(find.text('Taxi'), findsNothing);
  });

  testWidgets('el historial filtra por categoría (RF16)', (tester) async {
    backend
      ..agregarMovimiento(
        correo,
        monto: 3,
        categoria: 'Transporte',
        descripcion: 'Taxi',
      )
      ..agregarMovimiento(
        correo,
        monto: 15,
        categoria: 'Salud',
        descripcion: 'Medicinas',
      );
    await ingresar(tester);
    await irA(tester, 'Historial');
    expect(find.text('Taxi', skipOffstage: false), findsOneWidget);

    await tocar(tester, find.text('Categoría'));
    await tocar(tester, find.text('Salud').last);
    expect(find.text('Medicinas'), findsOneWidget);
    expect(find.text('Taxi', skipOffstage: false), findsNothing);
    expect(backend.peticiones.last, 'GET /api/movimientos');
  });

  testWidgets('presupuesto avisa excesos y define límites (CU13, RF14)', (
    tester,
  ) async {
    backend
      ..agregarMovimiento(correo, monto: 400, fuente: 'Sueldo')
      ..agregarMovimiento(correo, monto: 25, categoria: 'Servicios')
      ..agregarLimite(correo, 'Servicios', 24);
    await ingresar(tester);
    await irA(tester, 'Presupuesto');

    expect(
      find.text(r'Superaste el límite de Servicios por $1,00.'),
      findsOneWidget,
    );

    await tocar(tester, find.byTooltip('Definir límite'));
    await elegir(tester, 'Alimentación');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Límite mensual'),
      '0',
    );
    await tocar(tester, find.text('Guardar límite'));
    expect(find.text('El límite debe ser mayor que 0'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Límite mensual'),
      '50',
    );
    await tocar(tester, find.text('Guardar límite'));
    expect(find.text('Límite guardado.'), findsOneWidget);
    await tester.scrollUntilVisible(find.text(r'$0,00 de $50,00'), 300);
    expect(find.text(r'$0,00 de $50,00'), findsOneWidget);
  });

  testWidgets('la voz avisa que aún no está disponible y ofrece escribir', (
    tester,
  ) async {
    await ingresar(tester);
    await tocar(tester, find.widgetWithText(FloatingActionButton, 'Dictar'));

    expect(find.text('Aún no disponible'), findsOneWidget);
    await tocar(tester, find.byIcon(Icons.mic_off_rounded));
    expect(find.text(textoVozNoDisponible), findsOneWidget);

    await tocar(tester, find.text('Escribirlo'));
    expect(find.text('Nuevo gasto'), findsOneWidget);
  });
}
