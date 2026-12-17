import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vozgasto/controllers/voz_controller.dart';
import 'package:vozgasto/models/movimiento.dart';
import 'package:vozgasto/models/presupuesto.dart';
import 'package:vozgasto/services/reconocedor_voz.dart';
import 'package:vozgasto/services/servicios.dart';
import 'package:vozgasto/services/servidor_store.dart';
import 'package:vozgasto/views/voz/mensaje_guardado.dart';
import 'package:vozgasto/views/vozgasto_app.dart';

import '../soporte/almacen_en_memoria.dart';
import '../soporte/backend_falso.dart';
import '../soporte/reconocedor_falso.dart';

/// Registro por voz de punta a punta (CU10; HU8, HU9 y HU10).
void main() {
  const correo = 'ana@example.com';
  const frase = 'gasté 12 dólares en comida';
  late BackendFalso backend;
  late ReconocedorFalso reconocedor;

  setUp(() {
    backend = BackendFalso()
      ..crearCuenta(correo, 'ClaveSegura1', nombre: 'Ana')
      ..agregarMovimiento(correo, monto: 800, fuente: 'Salario')
      ..agregarLimite(correo, 'Alimentación', 100)
      ..entender(
        frase,
        monto: 12,
        categoria: 'Alimentación',
        descripcion: 'Comida',
      );
    reconocedor = ReconocedorFalso();
  });

  Future<void> tocar(WidgetTester tester, Finder objetivo) async {
    await tester.ensureVisible(objetivo);
    await tester.pumpAndSettle();
    await tester.tap(objetivo);
    await tester.pumpAndSettle();
  }

  Future<void> abrirDictado(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      VozGastoApp(
        servicios: Servicios.crear(
          cliente: backend.cliente,
          almacen: AlmacenEnMemoria(),
          servidor: ServidorEnMemoria(),
          reconocedor: reconocedor,
          baseUrl: 'http://api.local',
        ),
      ),
    );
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
    await tocar(tester, find.widgetWithText(FloatingActionButton, 'Dictar'));
  }

  Future<void> decir(WidgetTester tester, String texto) async {
    await tocar(tester, find.byIcon(Icons.mic_rounded).last);
    expect(find.text('Te escucho…'), findsOneWidget);
    reconocedor.decir(texto);
    await tester.pumpAndSettle();
  }

  testWidgets('dicta, confirma y muestra los saldos (CP-10-01)', (
    tester,
  ) async {
    await abrirDictado(tester);
    await decir(tester, frase);

    expect(find.text('¿Es correcto?'), findsOneWidget);
    expect(find.text(r'$12,00'), findsOneWidget);
    expect(find.text('Alimentación'), findsOneWidget);
    expect(find.text('Hoy'), findsOneWidget);
    expect(backend.totalMovimientos, 1);

    await tocar(tester, find.text('Confirmar'));
    expect(backend.totalMovimientos, 2);
    expect(
      find.text(
        r'Gasto registrado. Te quedan $788,00; en Alimentación, $88,00.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('sin monto avisa y ofrece escribirlo (CP-10-02)', (tester) async {
    backend.entender(
      'compré comida',
      categoria: 'Alimentación',
      avisos: {'SIN_MONTO': 'No entendí el monto'},
    );
    await abrirDictado(tester);
    await decir(tester, 'compré comida');

    expect(find.text('No entendí el monto.'), findsOneWidget);
    expect(backend.totalMovimientos, 1);

    await tocar(tester, find.text('Escribirlo'));
    expect(find.text('Nuevo gasto'), findsOneWidget);
    expect(find.text('Alimentación'), findsOneWidget);
  });

  testWidgets('descartar no guarda nada (CP-10-03)', (tester) async {
    await abrirDictado(tester);
    await decir(tester, frase);
    await tocar(tester, find.text('Descartar'));

    expect(find.text('¿Es correcto?'), findsNothing);
    expect(backend.totalMovimientos, 1);
  });

  testWidgets('corrige la categoría y después confirma (HU10 C2)', (
    tester,
  ) async {
    backend.entender('gasté 10', monto: 10, categoria: 'Otros');
    await abrirDictado(tester);
    await decir(tester, 'gasté 10');
    await tocar(tester, find.text('Corregir'));
    expect(find.text('10,00'), findsOneWidget);

    await tocar(tester, find.byType(DropdownButtonFormField<int>));
    await tocar(tester, find.text('Salud').last);
    await tocar(tester, find.text('Usar estos datos'));

    expect(find.text('¿Es correcto?'), findsOneWidget);
    expect(find.text('Salud'), findsOneWidget);
    expect(backend.totalMovimientos, 1);

    await tocar(tester, find.text('Confirmar'));
    expect(backend.totalMovimientos, 2);
    expect(find.textContaining('Gasto registrado.'), findsOneWidget);
  });

  testWidgets('dicta un ingreso con su fuente (HU9 C1)', (tester) async {
    backend.entender(
      'me pagaron 800 de salario',
      monto: 800,
      fuente: 'Salario',
    );
    await abrirDictado(tester);
    await decir(tester, 'me pagaron 800 de salario');
    expect(find.text('Ingreso'), findsOneWidget);
    expect(find.text('Salario'), findsOneWidget);

    await tocar(tester, find.text('Confirmar'));
    expect(
      find.text(r'Ingreso registrado. Te quedan $1.600,00.'),
      findsOneWidget,
    );
  });

  testWidgets('un dato inválido obliga a corregir (CU10 4d)', (tester) async {
    backend.entender(
      'gasté veinte mil',
      monto: 20000,
      categoria: 'Otros',
      avisos: {'MONTO_INVALIDO': 'El monto no es válido'},
    );
    await abrirDictado(tester);
    await decir(tester, 'gasté veinte mil');

    expect(find.text('El monto no es válido.'), findsOneWidget);
    expect(find.text('Confirmar'), findsNothing);
    expect(find.text('Corregir'), findsOneWidget);
  });

  testWidgets('si la voz falla abre el formulario con el texto (HU9 CR)', (
    tester,
  ) async {
    await abrirDictado(tester);
    await tocar(tester, find.byIcon(Icons.mic_rounded).last);
    reconocedor.reconocer('me pagaron 800', esFinal: false);
    reconocedor.fallar(FallaVoz.servicio);
    await tester.pumpAndSettle();

    expect(find.text('Nuevo gasto'), findsOneWidget);
    expect(find.textContaining('El servicio de voz no respondió'), findsOne);
    expect(find.text('me pagaron 800'), findsOneWidget);

    await tocar(tester, find.text('Ingreso').last);
    expect(find.text('me pagaron 800'), findsOneWidget);
    expect(backend.totalMovimientos, 1);
  });

  testWidgets('sin permiso explica cómo activarlo (CU10 2a)', (tester) async {
    reconocedor.disponibilidad = DisponibilidadVoz.sinPermiso;
    await abrirDictado(tester);
    await tocar(tester, find.byIcon(Icons.mic_rounded).last);

    expect(find.text(VozController.mensajeSinPermiso), findsOneWidget);
    await tocar(tester, find.text('Escribirlo'));
    expect(find.text('Nuevo gasto'), findsOneWidget);
  });

  testWidgets('si la sesión termina al dictar, vuelve al ingreso', (
    tester,
  ) async {
    await abrirDictado(tester);
    backend.revocarSesiones();
    await decir(tester, frase);
    expect(find.text('Iniciar sesión'), findsWidgets);
    expect(find.text('¿Es correcto?'), findsNothing);
  });

  group('mensaje al guardar', () {
    Movimiento gasto({DateTime? fecha}) => Movimiento(
      id: 1,
      tipo: TipoMovimiento.gasto,
      monto: 12,
      fecha: fecha ?? DateTime(2026, 12, 16),
      categoriaId: 1,
      categoria: 'Alimentación',
    );

    ResumenMes resumen(double disponible, {double? enCategoria}) => ResumenMes(
      anio: 2026,
      mes: 12,
      ingresos: 0,
      gastos: 0,
      disponible: disponible,
      porcentajeUsado: null,
      categorias: [
        SaldoCategoria(
          categoriaId: 1,
          categoria: 'Alimentación',
          gastado: 12,
          disponible: enCategoria,
        ),
      ],
    );

    test('muestra el déficit (RN7) y el exceso del límite', () {
      expect(
        mensajeGuardado(gasto(), resumen(-12)),
        r'Gasto registrado. Tienes un déficit de $12,00.',
      );
      expect(
        mensajeGuardado(gasto(), resumen(50, enCategoria: -5)),
        r'Gasto registrado. Te quedan $50,00. Te pasaste por $5,00 en '
        'Alimentación.',
      );
    });

    test('un gasto del mes anterior no muestra el saldo de este (RN2)', () {
      expect(
        mensajeGuardado(gasto(fecha: DateTime(2026, 11, 30)), resumen(50)),
        'Gasto registrado en noviembre.',
      );
    });

    test('sin saldos solo confirma', () {
      expect(mensajeGuardado(gasto(), null), 'Gasto registrado.');
    });
  });
}
