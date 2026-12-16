import 'package:material_ui/material_ui.dart';

import '../tema/app_tema.dart';

class EstadoVacio extends StatelessWidget {
  const EstadoVacio({
    super.key,
    required this.icono,
    required this.titulo,
    this.descripcion,
  });

  final IconData icono;
  final String titulo;
  final String? descripcion;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
    child: Column(
      children: [
        CircleAvatar(
          radius: 34,
          backgroundColor: AppColores.mentaClara,
          child: Icon(icono, size: 34, color: AppColores.acento),
        ),
        const SizedBox(height: 16),
        Text(
          titulo,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 16,
            color: AppColores.tinta,
          ),
        ),
        if (descripcion != null) ...[
          const SizedBox(height: 6),
          Text(
            descripcion!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColores.tintaSuave),
          ),
        ],
      ],
    ),
  );
}
