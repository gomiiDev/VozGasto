import 'package:material_ui/material_ui.dart';

import '../tema/app_tema.dart';

class Cifra {
  const Cifra(this.valor, this.etiqueta, {this.color = Colors.white});

  final String valor;
  final String etiqueta;
  final Color color;
}

/// Tarjeta oscura con una cifra principal y otras secundarias debajo.
class TarjetaCifras extends StatelessWidget {
  const TarjetaCifras({
    super.key,
    required this.etiqueta,
    required this.valor,
    this.detalle,
    this.cifras = const [],
    this.pie,
  });

  final String etiqueta;
  final String valor;
  final String? detalle;
  final List<Cifra> cifras;

  /// Contenido extra al final, por ejemplo una barra de progreso.
  final Widget? pie;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [AppColores.tinta, Color(0xFF1F4252)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etiqueta,
          style: const TextStyle(color: AppColores.textoSobreTinta),
        ),
        const SizedBox(height: 4),
        Semantics(
          label: '$etiqueta: $valor',
          excludeSemantics: true,
          child: Text(
            valor,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
        ),
        if (detalle != null) ...[
          const SizedBox(height: 2),
          Text(
            detalle!,
            style: const TextStyle(color: AppColores.textoSobreTinta),
          ),
        ],
        if (pie != null) ...[const SizedBox(height: 16), pie!],
        if (cifras.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.12)),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final cifra in cifras)
                Expanded(
                  child: Semantics(
                    label: '${cifra.etiqueta}: ${cifra.valor}',
                    excludeSemantics: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          cifra.etiqueta,
                          style: const TextStyle(
                            color: AppColores.textoSobreTinta,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          cifra.valor,
                          style: TextStyle(
                            color: cifra.color,
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    ),
  );
}
