import 'package:material_ui/material_ui.dart';

import '../tema/app_tema.dart';

/// Mensaje que se muestra mientras el registro por voz no está listo.
const textoVozNoDisponible =
    'El registro por voz aún no está disponible. Llegará en un próximo sprint; '
    'por ahora puedes escribir el movimiento.';

const _frasesDeEjemplo = [
  'Gasté 4,50 en el almuerzo',
  'Pagué 25 dólares del plan de celular',
  'Recibí 450 de mi sueldo',
];

/// Abre la pantalla de registro por voz (CU10). Si la persona elige
/// escribirlo, se llama a [alEscribir] para abrir el registro manual
/// (CU10 2a).
Future<void> abrirRegistroPorVoz(
  BuildContext context, {
  required VoidCallback? alEscribir,
}) async {
  final escribir = await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => VozView(puedeEscribir: alEscribir != null),
    ),
  );
  if (escribir == true && context.mounted) alEscribir?.call();
}

/// Registro de un movimiento dictando una frase (CU10 a CU12).
///
/// Todavía no graba: el reconocimiento con `speech_to_text` y la
/// interpretación en el servidor llegan en un próximo sprint. Mientras tanto
/// el micrófono avisa que no está disponible.
class VozView extends StatefulWidget {
  const VozView({super.key, this.puedeEscribir = true});

  final bool puedeEscribir;

  @override
  State<VozView> createState() => _VozViewState();
}

class _VozViewState extends State<VozView> {
  // El aviso va dentro de la pantalla: un SnackBar taparía «Escribirlo».
  bool _avisado = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColores.tinta,
    appBar: AppBar(
      backgroundColor: AppColores.tinta,
      foregroundColor: Colors.white,
      title: const Text(
        'Dictar',
        style: TextStyle(
          color: Colors.white,
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
      ),
      leading: IconButton(
        tooltip: 'Cerrar',
        icon: const Icon(Icons.close),
        onPressed: () => Navigator.pop(context),
      ),
    ),
    body: SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            child: Column(
              children: [
                const Text(
                  '¿Qué registraste?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Di el monto, en qué lo gastaste o de dónde vino el ingreso.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColores.textoSobreTinta),
                ),
                const SizedBox(height: 40),
                Container(
                  width: 200,
                  height: 200,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColores.menta.withValues(alpha: 0.06),
                  ),
                  child: Semantics(
                    button: true,
                    label: 'Empezar a dictar (aún no disponible)',
                    child: Material(
                      color: AppColores.tintaSuave,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => setState(() => _avisado = true),
                        child: const SizedBox.square(
                          dimension: 112,
                          child: Icon(
                            Icons.mic_off_rounded,
                            size: 52,
                            color: AppColores.textoSobreTinta,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColores.advertenciaFondo,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Aún no disponible',
                    style: TextStyle(
                      color: AppColores.advertenciaTexto,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  child: _avisado
                      ? const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Text(
                            textoVozNoDisponible,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white),
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
                const SizedBox(height: 32),
                const Text(
                  'Cuando esté listo podrás decir frases como:',
                  style: TextStyle(color: AppColores.textoSobreTinta),
                ),
                const SizedBox(height: 12),
                for (final frase in _frasesDeEjemplo)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.15),
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.format_quote_rounded,
                            color: AppColores.menta,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              frase,
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (widget.puedeEscribir) ...[
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColores.menta,
                      foregroundColor: AppColores.tinta,
                    ),
                    onPressed: () => Navigator.pop(context, true),
                    icon: const Icon(Icons.keyboard_outlined),
                    label: const Text('Escribirlo'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
