import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

import '../tema/app_tema.dart';
import 'marca.dart';

/// Se muestra mientras se valida la sesión guardada.
class PantallaCarga extends StatelessWidget {
  const PantallaCarga({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: AppColores.tinta,
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Marca(),
          SizedBox(height: 32),
          CircularProgressIndicator(color: AppColores.menta),
        ],
      ),
    ),
  );
}

/// La sesión guardada no se pudo validar porque el servidor no respondió.
class PantallaSinConexion extends StatelessWidget {
  const PantallaSinConexion({
    super.key,
    required this.mensaje,
    required this.servidor,
    required this.alReintentar,
    required this.alUsarOtraCuenta,
    required this.alCambiarServidor,
  });

  final String mensaje;
  final String servidor;
  final VoidCallback alReintentar;
  final VoidCallback alUsarOtraCuenta;
  final VoidCallback alCambiarServidor;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircleAvatar(
                  radius: 40,
                  backgroundColor: AppColores.neutroClaro,
                  child: Icon(
                    Icons.cloud_off_rounded,
                    size: 40,
                    color: AppColores.tintaSuave,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'No pudimos conectar',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColores.tinta,
                  ),
                ),
                const SizedBox(height: 8),
                Text(mensaje, textAlign: TextAlign.center),
                const SizedBox(height: 6),
                Text(
                  'Servidor: $servidor',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColores.tintaSuave,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: alReintentar,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: alUsarOtraCuenta,
                  child: const Text('Ingresar con otra cuenta'),
                ),
                if (kDebugMode)
                  TextButton.icon(
                    onPressed: alCambiarServidor,
                    icon: const Icon(Icons.dns_outlined, size: 18),
                    label: const Text('Cambiar servidor'),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
