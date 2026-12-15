import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vozgasto/services/servicios.dart';
import 'package:vozgasto/services/servidor_store.dart';
import 'package:vozgasto/views/voz/voz_view.dart';
import 'package:vozgasto/views/vozgasto_app.dart';

import '../soporte/almacen_en_memoria.dart';
import '../soporte/backend_falso.dart';

/// Historial, registro manual y voz contra el backend falso.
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

  testWidgets('registra un gasto y aparece en el historial', (tester) async {
    await ingresar(tester);
    expect(find.text('Movimientos'), findsOneWidget);

    await tocar(tester, find.byTooltip('Registrar manualmente'));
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
    expect(find.text('Almuerzo', skipOffstage: false), findsOneWidget);
  });

  testWidgets('un ingreso pide su fuente (RF3)', (tester) async {
    await ingresar(tester);
    await tocar(tester, find.byTooltip('Registrar manualmente'));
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
    expect(find.text(r'+$450,00'), findsWidgets);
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
