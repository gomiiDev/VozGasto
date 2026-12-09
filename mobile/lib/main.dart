import 'package:material_ui/material_ui.dart';

import 'services/servicios.dart';
import 'views/vozgasto_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final servicios = Servicios.crear();
  await servicios.cargarServidorGuardado();
  runApp(VozGastoApp(servicios: servicios));
}
