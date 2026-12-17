import 'package:material_ui/material_ui.dart';

import '../../models/categoria.dart';
import '../../models/movimiento.dart';
import '../../models/propuesta_voz.dart';
import '../../utils/formato.dart';
import '../categorias/icono_categoria.dart';
import '../comun/boton_principal.dart';
import '../comun/mensaje_banner.dart';
import '../tema/app_tema.dart';

/// Lo que la app entendió, para confirmarlo, corregirlo o descartarlo
/// (CU12, HU10). Nada se guarda hasta confirmar (RN3).
class PropuestaView extends StatelessWidget {
  const PropuestaView({
    super.key,
    required this.propuesta,
    required this.categorias,
    required this.alConfirmar,
    required this.alCorregir,
    required this.alDescartar,
    this.guardando = false,
    this.error,
  });

  final PropuestaVoz propuesta;
  final List<Categoria> categorias;
  final VoidCallback alConfirmar;
  final VoidCallback alCorregir;
  final VoidCallback alDescartar;
  final bool guardando;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final borrador = propuesta.borrador;
    final esGasto = borrador.tipo == TipoMovimiento.gasto;
    final categoria = categorias
        .where((c) => c.id == borrador.categoriaId)
        .firstOrNull;
    final monto = borrador.monto;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '¿Es correcto?',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '«${propuesta.texto}»',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColores.textoSobreTinta),
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Column(
              children: [
                Text(
                  borrador.tipo.etiqueta,
                  style: const TextStyle(color: AppColores.tintaSuave),
                ),
                Text(
                  monto == null ? 'Sin monto' : formatearDinero(monto),
                  style: const TextStyle(
                    color: AppColores.tinta,
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                if (esGasto)
                  _Dato(
                    icono: categoria == null
                        ? Icons.category_outlined
                        : iconoDe(categoria),
                    etiqueta: 'Categoría',
                    valor: categoria?.nombre ?? 'Elige una categoría',
                  )
                else
                  _Dato(
                    icono: Icons.south_west_rounded,
                    etiqueta: 'Fuente',
                    valor: borrador.fuente ?? 'Sin fuente',
                  ),
                _Dato(
                  icono: Icons.event_outlined,
                  etiqueta: 'Fecha',
                  valor: fechaRelativa(borrador.fecha),
                ),
                if (esGasto && borrador.descripcion != null)
                  _Dato(
                    icono: Icons.notes_rounded,
                    etiqueta: 'Descripción',
                    valor: borrador.descripcion!,
                  ),
              ],
            ),
          ),
        ),
        for (final aviso in propuesta.avisos) ...[
          const SizedBox(height: 12),
          MensajeBanner.advertencia('${aviso.mensaje}.'),
        ],
        if (error != null) ...[
          const SizedBox(height: 12),
          MensajeBanner.error(error!),
        ],
        const SizedBox(height: 24),
        // Con un dato por revisar solo se puede corregir (CU10 4d).
        if (propuesta.puedeConfirmar) ...[
          BotonPrincipal(
            texto: 'Confirmar',
            icono: Icons.check_rounded,
            cargando: guardando,
            alPresionar: alConfirmar,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
            onPressed: guardando ? null : alCorregir,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Corregir'),
          ),
        ] else
          BotonPrincipal(
            texto: 'Corregir',
            icono: Icons.edit_outlined,
            alPresionar: alCorregir,
          ),
        const SizedBox(height: 4),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: AppColores.textoSobreTinta,
            minimumSize: const Size(0, 48),
          ),
          onPressed: guardando ? null : alDescartar,
          child: const Text('Descartar'),
        ),
      ],
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({
    required this.icono,
    required this.etiqueta,
    required this.valor,
  });

  final IconData icono;
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icono, color: AppColores.acento),
    title: Text(valor),
    subtitle: Text(etiqueta),
  );
}
