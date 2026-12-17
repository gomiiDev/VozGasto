import 'package:material_ui/material_ui.dart';

import '../../controllers/voz_controller.dart';
import '../../models/categoria.dart';
import '../../models/movimiento.dart';
import '../../models/propuesta_voz.dart';
import '../movimientos/movimiento_formulario_view.dart';
import '../tema/app_tema.dart';
import 'propuesta_view.dart';

const _frasesDeEjemplo = [
  'Gasté 4,50 en el almuerzo',
  'Ayer pagué un dólar cincuenta de bus',
  'Recibí 450 de mi sueldo',
];

/// Cómo terminó la pantalla de voz. Si se cerró o se descartó la propuesta,
/// el resultado es nulo y no se guardó nada.
sealed class SalidaVoz {
  const SalidaVoz();
}

class VozGuardada extends SalidaVoz {
  const VozGuardada(this.movimiento);
  final Movimiento movimiento;
}

/// La persona prefiere escribir, o falló la voz (CU10 2a, 4a y 4b).
class VozAEscribir extends SalidaVoz {
  const VozAEscribir(this.borrador);
  final MovimientoBorrador? borrador;
}

/// Abre el registro por voz (CU10). Se encarga de liberar [controller].
Future<SalidaVoz?> abrirRegistroPorVoz(
  BuildContext context, {
  required VozController controller,
  required List<Categoria> categorias,
}) => Navigator.push<SalidaVoz>(
  context,
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => VozView(controller: controller, categorias: categorias),
  ),
);

/// Registro de un movimiento dictando una frase (CU10 a CU12).
class VozView extends StatefulWidget {
  const VozView({
    super.key,
    required this.controller,
    required this.categorias,
  });

  final VozController controller;
  final List<Categoria> categorias;

  @override
  State<VozView> createState() => _VozViewState();
}

class _VozViewState extends State<VozView> {
  VozController get _voz => widget.controller;

  @override
  void initState() {
    super.initState();
    _voz.addListener(_alCambiar);
  }

  @override
  void dispose() {
    _voz
      ..removeListener(_alCambiar)
      ..dispose();
    super.dispose();
  }

  void _alCambiar() {
    if (!mounted) return;
    if (_voz.estado == EstadoVoz.escribir) {
      // RNF7: se pasa al formulario con lo que se alcanzó a reconocer.
      _voz.removeListener(_alCambiar);
      // Si ya se está cerrando, no hay que cerrar otra pantalla.
      if (ModalRoute.of(context)?.isCurrent ?? false) _escribir();
      return;
    }
    setState(() {});
  }

  void _escribir() => Navigator.pop(context, VozAEscribir(_voz.borrador));

  Future<void> _confirmar() async {
    final guardado = await _voz.confirmar();
    if (guardado != null && mounted) {
      Navigator.pop(context, VozGuardada(guardado));
    }
  }

  Future<void> _corregir() => abrirFormularioMovimiento(
    context,
    categorias: widget.categorias,
    borrador: _voz.propuesta?.borrador,
    textoGuardar: 'Usar estos datos',
    alGuardar: (datos) async => _voz.corregir(datos),
  );

  @override
  Widget build(BuildContext context) {
    final propuesta = _voz.propuesta;
    return PopScope(
      canPop: !_voz.guardando,
      child: Scaffold(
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
            onPressed: _voz.guardando ? null : () => Navigator.pop(context),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                child: _voz.estado == EstadoVoz.propuesta && propuesta != null
                    ? PropuestaView(
                        propuesta: propuesta,
                        categorias: widget.categorias,
                        guardando: _voz.guardando,
                        error: _voz.mensaje,
                        alConfirmar: _confirmar,
                        alCorregir: _corregir,
                        alDescartar: () => Navigator.pop(context),
                      )
                    : _Dictado(voz: _voz, alEscribir: _escribir),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Dictado extends StatelessWidget {
  const _Dictado({required this.voz, required this.alEscribir});

  final VozController voz;
  final VoidCallback alEscribir;

  @override
  Widget build(BuildContext context) {
    final (titulo, ayuda) = switch (voz.estado) {
      EstadoVoz.escuchando => (
        'Te escucho…',
        'Toca el micrófono cuando termines.',
      ),
      EstadoVoz.interpretando => ('Un momento…', 'Estoy entendiendo la frase.'),
      _ => (
        '¿Qué registraste?',
        'Toca el micrófono y di el monto, en qué lo gastaste o de dónde vino '
            'el ingreso.',
      ),
    };
    return Column(
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          ayuda,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColores.textoSobreTinta),
        ),
        const SizedBox(height: 32),
        _Microfono(voz: voz),
        const SizedBox(height: 24),
        if (voz.texto.isNotEmpty)
          Text(
            '«${voz.texto}»',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 20),
          ),
        if (voz.mensaje != null) ...[
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColores.advertenciaFondo,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                voz.mensaje!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColores.advertenciaTexto),
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: AppColores.menta,
            foregroundColor: AppColores.tinta,
          ),
          onPressed: alEscribir,
          icon: const Icon(Icons.keyboard_outlined),
          label: const Text('Escribirlo'),
        ),
        if (voz.estado == EstadoVoz.listo) ...[
          const SizedBox(height: 32),
          const Text(
            'Puedes decir frases como:',
            style: TextStyle(color: AppColores.textoSobreTinta),
          ),
          const SizedBox(height: 12),
          for (final frase in _frasesDeEjemplo) _Ejemplo(frase),
        ],
      ],
    );
  }
}

class _Microfono extends StatelessWidget {
  const _Microfono({required this.voz});

  final VozController voz;

  @override
  Widget build(BuildContext context) {
    final escuchando = voz.estado == EstadoVoz.escuchando;
    final ocupado =
        voz.estado == EstadoVoz.preparando ||
        voz.estado == EstadoVoz.interpretando;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: 200,
      height: 200,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColores.menta.withValues(alpha: escuchando ? 0.25 : 0.06),
      ),
      child: Semantics(
        button: true,
        enabled: !ocupado,
        label: escuchando ? 'Terminar de dictar' : 'Empezar a dictar',
        child: Material(
          color: escuchando ? AppColores.menta : AppColores.acento,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: ocupado ? null : (escuchando ? voz.terminar : voz.dictar),
            child: SizedBox.square(
              dimension: 112,
              child: ocupado
                  ? const Padding(
                      padding: EdgeInsets.all(34),
                      child: CircularProgressIndicator(color: Colors.white),
                    )
                  : Icon(
                      escuchando ? Icons.stop_rounded : Icons.mic_rounded,
                      size: 52,
                      color: escuchando ? AppColores.tinta : Colors.white,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Ejemplo extends StatelessWidget {
  const _Ejemplo(this.frase);

  final String frase;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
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
          child: Text(frase, style: const TextStyle(color: Colors.white)),
        ),
      ],
    ),
  );
}
