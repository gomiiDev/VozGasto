import 'package:material_ui/material_ui.dart';

import '../../controllers/resumen_controller.dart';
import '../../models/movimiento.dart';
import '../../models/presupuesto.dart';
import '../../utils/formato.dart';
import '../categorias/icono_categoria.dart';
import '../comun/encabezado.dart';
import '../comun/estado_vacio.dart';
import '../comun/mensaje_banner.dart';
import '../comun/tarjeta_cifras.dart';
import '../movimientos/movimiento_tile.dart';
import '../presupuesto/barra_limite.dart';
import '../tema/app_tema.dart';

/// Pantalla inicial de la sesión: saldo disponible del mes (CU14), límites
/// más comprometidos, gasto por categoría (CU17) y últimos movimientos.
class ResumenView extends StatelessWidget {
  const ResumenView({
    super.key,
    required this.controller,
    required this.nombreUsuario,
    required this.alDictar,
    required this.alRegistrar,
    required this.alTocarMovimiento,
    required this.alVerMovimientos,
    required this.alVerPresupuesto,
  });

  final ResumenController controller;
  final String nombreUsuario;

  /// Nulo si la cuenta no puede registrar movimientos.
  final VoidCallback? alDictar;

  /// Nulo si la cuenta no puede registrar movimientos.
  final ValueChanged<TipoMovimiento>? alRegistrar;
  final ValueChanged<Movimiento> alTocarMovimiento;
  final VoidCallback alVerMovimientos;
  final VoidCallback alVerPresupuesto;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final resumen = controller.resumen;
      return RefreshIndicator(
        onRefresh: controller.cargar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
          children: [
            EncabezadoPantalla(
              antetitulo: 'Hola, $nombreUsuario',
              titulo: 'Tu mes',
              descripcion: mesYAnio(controller.mes),
            ),
            const SizedBox(height: 20),
            if (resumen == null && controller.cargando)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (controller.error != null) ...[
              MensajeBanner.error(controller.error!),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: controller.cargar,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reintentar'),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (resumen != null) ..._contenido(context, resumen),
          ],
        ),
      );
    },
  );

  List<Widget> _contenido(BuildContext context, ResumenMes resumen) {
    final registrar = alRegistrar;
    final conLimite = resumen.conLimite.take(3).toList();
    final porGasto = resumen.porGasto.take(5).toList();
    return [
      TarjetaCifras(
        etiqueta: 'Saldo disponible',
        valor: formatearDinero(resumen.disponible),
        detalle: 'de ${formatearDinero(resumen.ingresos)} de ingresos este mes',
        pie: BarraLimite(
          proporcion: resumen.proporcion,
          nivel: resumen.nivel,
          fondo: Colors.white.withValues(alpha: 0.15),
        ),
        cifras: [
          Cifra(
            formatearDinero(resumen.ingresos, conSigno: true),
            'Ingresos',
            color: AppColores.menta,
          ),
          Cifra(formatearDinero(-resumen.gastos), 'Gastos'),
        ],
      ),
      if (resumen.ingresos == 0) ...[
        const SizedBox(height: 12),
        // CU13 2a: sin ingresos el presupuesto del mes es $0 (RN2).
        const MensajeBanner.info(
          'Tu presupuesto del mes es la suma de tus ingresos. Registra un '
          'ingreso para empezar.',
        ),
      ],
      const SizedBox(height: 16),
      if (alDictar case final dictar?) _TarjetaDictar(alTocar: dictar),
      if (registrar != null) ...[
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => registrar(TipoMovimiento.ingreso),
                icon: const Icon(Icons.south_west_rounded),
                label: const Text('Ingreso'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => registrar(TipoMovimiento.gasto),
                icon: const Icon(Icons.north_east_rounded),
                label: const Text('Gasto'),
              ),
            ),
          ],
        ),
      ],
      if (conLimite.isNotEmpty) ...[
        const SizedBox(height: 24),
        TituloSeccion(
          'Límites por categoría',
          accion: 'Ver todos',
          alAccion: alVerPresupuesto,
        ),
        _TarjetaLimites(limites: conLimite, alTocar: alVerPresupuesto),
      ],
      if (porGasto.isNotEmpty) ...[
        const SizedBox(height: 24),
        const TituloSeccion('Gastos por categoría'),
        _GastosPorCategoria(gastos: porGasto),
      ],
      const SizedBox(height: 24),
      TituloSeccion(
        'Últimos movimientos',
        accion: controller.recientes.isEmpty ? null : 'Ver todos',
        alAccion: alVerMovimientos,
      ),
      if (controller.recientes.isEmpty)
        const EstadoVacio(
          icono: Icons.receipt_long_outlined,
          titulo: 'Aún no registras movimientos este mes',
        ),
      for (final movimiento in controller.recientes)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: MovimientoTile(
            key: ValueKey(movimiento.id),
            movimiento: movimiento,
            alTocar: () => alTocarMovimiento(movimiento),
          ),
        ),
    ];
  }
}

class _TarjetaDictar extends StatelessWidget {
  const _TarjetaDictar({required this.alTocar});

  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) => Card(
    color: AppColores.mentaClara,
    child: InkWell(
      borderRadius: BorderRadius.circular(AppTema.radio),
      onTap: alTocar,
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: AppColores.acento,
              child: Icon(Icons.mic_rounded, color: Colors.white, size: 28),
            ),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Registra hablando',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: AppColores.tinta,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Muy pronto: di «Gasté 4,50 en el almuerzo» y listo.',
                    style: TextStyle(color: AppColores.tintaSuave),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: AppColores.acento),
          ],
        ),
      ),
    ),
  );
}

/// Las categorías más cerca de su límite, con su disponible (RF13).
class _TarjetaLimites extends StatelessWidget {
  const _TarjetaLimites({required this.limites, required this.alTocar});

  final List<SaldoCategoria> limites;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      borderRadius: BorderRadius.circular(AppTema.radio),
      onTap: alTocar,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Column(
          children: [
            for (final saldo in limites)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          iconoPorNombre(saldo.categoria),
                          size: 20,
                          color: AppColores.acento,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            saldo.categoria,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColores.tinta,
                            ),
                          ),
                        ),
                        Text(
                          (saldo.disponible ?? 0) >= 0
                              ? 'Quedan ${formatearDinero(saldo.disponible ?? 0)}'
                              : 'Excedido ${formatearDinero(-(saldo.disponible ?? 0))}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: saldo.nivel == NivelLimite.normal
                                ? AppColores.tintaSuave
                                : colorDeNivel(saldo.nivel!),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    BarraLimite(
                      proporcion: saldo.proporcion,
                      nivel: saldo.nivel ?? NivelLimite.normal,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _GastosPorCategoria extends StatelessWidget {
  const _GastosPorCategoria({required this.gastos});

  final List<SaldoCategoria> gastos;

  @override
  Widget build(BuildContext context) {
    final mayor = gastos.first.gastado;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          children: [
            for (final saldo in gastos)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Icon(
                      iconoPorNombre(saldo.categoria),
                      size: 20,
                      color: AppColores.acento,
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 112,
                      child: Text(
                        saldo.categoria,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColores.tinta),
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: mayor <= 0 ? 0 : saldo.gastado / mayor,
                          minHeight: 8,
                          color: AppColores.acento,
                          backgroundColor: AppColores.neutroClaro,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 80,
                      child: Text(
                        formatearDinero(saldo.gastado),
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColores.tinta,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
