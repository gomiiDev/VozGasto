import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vozgasto/models/tokens.dart';
import 'package:vozgasto/services/servicios.dart';
import 'package:vozgasto/services/servidor_store.dart';
import 'package:vozgasto/views/cuenta/cuenta_view.dart';
import 'package:vozgasto/views/vozgasto_app.dart';

import '../soporte/almacen_en_memoria.dart';
import '../soporte/backend_falso.dart';

void main() {
  late BackendFalso backend;
  late AlmacenEnMemoria almacen;

  setUp(() {
    backend = BackendFalso()
      ..crearCuenta('ana@example.com', 'ClaveSegura1', nombre: 'Ana');
    almacen = AlmacenEnMemoria();
  });

  Future<void> abrirApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final servicios = Servicios.crear(
      cliente: backend.cliente,
      almacen: almacen,
      servidor: ServidorEnMemoria(),
      baseUrl: 'http://api.local',
    );
    await tester.pumpWidget(VozGastoApp(servicios: servicios));
    await tester.pumpAndSettle();
  }

  Future<void> tocar(WidgetTester tester, Finder objetivo) async {
    await tester.ensureVisible(objetivo);
    await tester.tap(objetivo);
    await tester.pumpAndSettle();
  }

  Finder campo(String etiqueta) => find.widgetWithText(TextFormField, etiqueta);

  Future<void> irA(WidgetTester tester, String pestana) =>
      tocar(tester, find.widgetWithText(NavigationDestination, pestana));

  testWidgets('el ingreso valida los campos antes de llamar al servidor', (
    tester,
  ) async {
    await abrirApp(tester);
    await tocar(tester, find.widgetWithText(FilledButton, 'Iniciar sesión'));
    expect(find.text('Escribe tu correo electrónico.'), findsOneWidget);
    expect(find.text('Escribe tu contraseña.'), findsOneWidget);
    expect(backend.peticiones, isEmpty);
  });

  testWidgets('credenciales incorrectas muestran el mensaje genérico', (
    tester,
  ) async {
    await abrirApp(tester);
    await tester.enterText(campo('Correo electrónico'), 'ana@example.com');
    await tester.enterText(campo('Contraseña'), 'Equivocada1');
    await tocar(tester, find.widgetWithText(FilledButton, 'Iniciar sesión'));
    expect(find.text('Correo o contraseña incorrectos'), findsOneWidget);
  });

  testWidgets('registro: valida confirmación, crea la cuenta y una categoría', (
    tester,
  ) async {
    await abrirApp(tester);
    await tocar(tester, find.text('Crear cuenta').first);
    await tester.enterText(campo('Nombre'), 'Luis');
    await tester.enterText(campo('Correo electrónico'), 'luis@example.com');
    await tester.enterText(campo('Contraseña'), 'ClaveSegura1');
    await tester.enterText(campo('Confirmar contraseña'), 'OtraClave12');
    await tocar(tester, find.widgetWithText(FilledButton, 'Crear cuenta'));
    expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);

    await tester.enterText(campo('Confirmar contraseña'), 'ClaveSegura1');
    await tocar(tester, find.widgetWithText(FilledButton, 'Crear cuenta'));
    expect(find.text('Movimientos'), findsOneWidget);
    await irA(tester, 'Categorías');
    expect(find.text('Mis categorías'), findsOneWidget);
    expect(find.text('Hola, Luis'), findsOneWidget);
    expect(find.text('Alimentación'), findsOneWidget);

    await tocar(tester, find.text('Nueva categoría'));
    await tester.enterText(find.byType(TextFormField).last, 'Viajes');
    await tocar(tester, find.text('Guardar'));
    expect(find.text('Categoría «Viajes» creada.'), findsOneWidget);
    await tocar(tester, find.widgetWithText(ChoiceChip, 'Mías'));
    expect(find.text('Viajes'), findsOneWidget);
  });

  testWidgets('las categorías predefinidas no ofrecen opciones de edición', (
    tester,
  ) async {
    backend.agregarCategoria('ana@example.com', 'Mascotas');
    await abrirApp(tester);
    await tester.enterText(campo('Correo electrónico'), 'ana@example.com');
    await tester.enterText(campo('Contraseña'), 'ClaveSegura1');
    await tocar(tester, find.widgetWithText(FilledButton, 'Iniciar sesión'));

    await irA(tester, 'Categorías');
    await tocar(tester, find.widgetWithText(ChoiceChip, 'Mías'));
    expect(find.byTooltip('Opciones de Mascotas'), findsOneWidget);
    await tocar(tester, find.widgetWithText(ChoiceChip, 'Predefinidas'));
    expect(find.text('Alimentación'), findsOneWidget);
    expect(find.byTooltip('Opciones de Alimentación'), findsNothing);
  });

  testWidgets('cerrar sesión desde Mi cuenta vuelve al ingreso', (
    tester,
  ) async {
    await abrirApp(tester);
    await tester.enterText(campo('Correo electrónico'), 'ana@example.com');
    await tester.enterText(campo('Contraseña'), 'ClaveSegura1');
    await tocar(tester, find.widgetWithText(FilledButton, 'Iniciar sesión'));

    await tocar(tester, find.text('Mi cuenta').last);
    expect(find.text('ana@example.com'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Cerrar sesión'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(CuentaView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tocar(tester, find.text('Cerrar sesión'));
    await tocar(tester, find.widgetWithText(FilledButton, 'Cerrar sesión'));

    expect(find.text('Bienvenido de nuevo'), findsOneWidget);
    expect(almacen.tokens, isNull);
    expect(backend.peticiones, contains('POST /api/auth/logout'));
  });

  testWidgets('sesión guardada sin servidor muestra la pantalla de reintento', (
    tester,
  ) async {
    almacen.tokens = Tokens(
      access: 'a',
      refresh: 'r',
      expiraEn: DateTime.now().add(const Duration(minutes: 10)),
    );
    backend.sinRed = true;
    await abrirApp(tester);
    expect(find.text('No pudimos conectar'), findsOneWidget);

    await tocar(tester, find.text('Ingresar con otra cuenta'));
    expect(find.text('Bienvenido de nuevo'), findsOneWidget);
  });

  testWidgets('el servidor se cambia desde la app sin recompilar', (
    tester,
  ) async {
    await abrirApp(tester);
    await tocar(tester, find.text('Servidor: http://api.local · Cambiar'));
    final url = find.widgetWithText(TextFormField, 'URL del servidor');

    await tester.enterText(url, 'sin-protocolo');
    await tocar(tester, find.text('Guardar'));
    expect(
      find.text('Usa el formato http://192.168.1.20:8000'),
      findsOneWidget,
    );

    await tester.enterText(url, 'http://192.168.1.50:8000/');
    await tocar(tester, find.text('Guardar'));
    expect(
      find.text('Servidor: http://192.168.1.50:8000 · Cambiar'),
      findsOneWidget,
    );

    await tester.enterText(campo('Correo electrónico'), 'ana@example.com');
    await tester.enterText(campo('Contraseña'), 'ClaveSegura1');
    await tocar(tester, find.widgetWithText(FilledButton, 'Iniciar sesión'));
    expect(find.text('Movimientos'), findsOneWidget);
    expect(backend.servidores.last, '192.168.1.50:8000');
  });
}
