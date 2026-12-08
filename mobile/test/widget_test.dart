import 'package:flutter_test/flutter_test.dart';
import 'package:vozgasto/controllers/app_controller.dart';
import 'package:vozgasto/services/api_client.dart';
import 'package:vozgasto/views/vozgasto_app.dart';

void main() {
  testWidgets('login y validación de campos vacíos', (tester) async {
    final controller = AppController(ApiClient())..starting = false;
    await tester.pumpWidget(
      VozGastoApp(controller: controller, initialize: false),
    );
    expect(find.text('Voz Gasto'), findsOneWidget);
    await tester.ensureVisible(find.text('Iniciar sesión'));
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe un correo válido.'), findsOneWidget);
    expect(find.text('Escribe tu contraseña.'), findsOneWidget);
    controller.dispose();
  });
  testWidgets('cuenta registrada muestra categorías y formulario', (
    tester,
  ) async {
    final controller = AppController(ApiClient())
      ..starting = false
      ..usuario = {
        'id': 1,
        'nombre': 'Antonio',
        'correo': 'antonio@example.com',
        'rol': 'USUARIO',
        'permisos': ['categorias:leer', 'categorias:escribir'],
      };
    await tester.pumpWidget(
      VozGastoApp(controller: controller, initialize: false),
    );
    expect(find.text('Mis categorías'), findsOneWidget);
    await tester.tap(find.text('Nueva categoría'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe al menos 2 caracteres.'), findsOneWidget);
    controller.dispose();
  });
}
