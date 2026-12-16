import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../controllers/resumen_controller.dart';
import '../../models/categoria.dart';
import '../../models/presupuesto.dart';
import '../../services/api_exception.dart';
import '../../utils/formato.dart';
import '../../utils/validadores.dart';
import '../categorias/icono_categoria.dart';
import '../comun/boton_principal.dart';
import '../comun/encabezado.dart';
import '../comun/estado_vacio.dart';
import '../comun/mensaje_banner.dart';
import '../comun/tarjeta_cifras.dart';
import '../tema/app_tema.dart';
import 'barra_limite.dart';

/// Presupuesto del mes (CU13), saldo disponible total y por categoría
/// (CU14, RF13) y avisos de límite (CU16, RF14).
///
/// El presupuesto del mes es la suma de sus ingresos (RN2); lo que la
/// persona define es el límite de cada categoría (RF12).
class PresupuestoView extends StatelessWidget {
  const PresupuestoView({
    super.key,
    required this.controller,
    required this.categorias,
    required this.puedeEditar,
  });

  final ResumenController controller;

  /// Categorías activas a las que se puede poner límite.
  final List<Categoria> categorias;
  final bool puedeEditar;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final resumen = controller.resumen;
      return RefreshIndicator(
        onRefresh: controller.cargar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            EncabezadoPantalla(
              antetitulo: mesYAnio(controller.mes),
              titulo: 'Presupuesto',
              descripcion: 'Reparte tus ingresos del mes por categoría.',
              accion: puedeEditar
                  ? IconButton.filledTonal(
                      tooltip: 'Definir límite',
                      onPressed: () => _definirLimite(context),
                      icon: const Icon(Icons.add_chart_rounded),
                    )
                  : null,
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
            ],
            if (resumen != null) ..._contenido(context, resumen),
          ],
        ),
      );
    },
  );

  List<Widget> _contenido(BuildContext context, ResumenMes resumen) {
    final limites = resumen.conLimite;
    return [
      TarjetaCifras(
        etiqueta: 'Saldo disponible',
        valor: formatearDinero(resumen.disponible),
        detalle: 'de ${formatearDinero(resumen.ingresos)} de ingresos este mes',
        pie: BarraLimite(
          proporcion: resumen.proporcion,
          nivel: resumen.nivel,
          fondo: Colors.white.withValues(alpha: 0.15),
          alto: 10,
        ),
        cifras: [
          Cifra(formatearDinero(resumen.gastos), 'Gastado'),
          Cifra(
            resumen.porcentajeUsado == null
                ? '—'
                : '${resumen.porcentajeUsado} %',
            'Usado',
          ),
          Cifra('${diasRestantesDelMes()}', 'Días restantes'),
        ],
      ),
      const SizedBox(height: 12),
      const MensajeBanner.info(
        'Tu presupuesto es la suma de tus ingresos del mes. Lo que sobre no '
        'pasa al mes siguiente.',
      ),
      for (final saldo in resumen.conAviso) ...[
        const SizedBox(height: 8),
        // RF14: aviso al 80 % y al superar el límite.
        if (saldo.nivel == NivelLimite.excedido)
          MensajeBanner.error(
            'Superaste el límite de ${saldo.categoria} por '
            '${formatearDinero(-(saldo.disponible ?? 0))}.',
          )
        else
          MensajeBanner.advertencia(
            'Ya usaste el ${saldo.porcentaje} % del límite de '
            '${saldo.categoria}.',
          ),
      ],
      const SizedBox(height: 24),
      const TituloSeccion('Límites por categoría'),
      if (limites.isEmpty)
        EstadoVacio(
          icono: Icons.savings_outlined,
          titulo: 'Aún no defines límites este mes',
          descripcion: puedeEditar
              ? 'Ponle un tope a una categoría y te avisamos al llegar al 80 %.'
              : null,
        ),
      for (final saldo in limites)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: _LimiteTile(
            saldo: saldo,
            alTocar: puedeEditar
                ? () => _definirLimite(context, saldo: saldo)
                : null,
          ),
        ),
      if (puedeEditar) ...[
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _definirLimite(context),
          icon: const Icon(Icons.add),
          label: Text(
            limites.isEmpty
                ? 'Definir un límite'
                : 'Definir límite a otra categoría',
          ),
        ),
      ],
    ];
  }

  Future<void> _definirLimite(
    BuildContext context, {
    SaldoCategoria? saldo,
  }) async {
    final mensaje = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _FormularioLimite(
        controller: controller,
        categorias: categorias,
        saldo: saldo,
      ),
    );
    if (mensaje == null || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensaje)));
  }
}

class _LimiteTile extends StatelessWidget {
  const _LimiteTile({required this.saldo, required this.alTocar});

  final SaldoCategoria saldo;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    final nivel = saldo.nivel ?? NivelLimite.normal;
    final color = colorDeNivel(nivel);
    final disponible = saldo.disponible ?? 0;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTema.radio),
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppColores.mentaClara,
                    child: Icon(
                      iconoPorNombre(saldo.categoria),
                      color: AppColores.acento,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          saldo.categoria,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColores.tinta,
                          ),
                        ),
                        Text(
                          '${formatearDinero(saldo.gastado)} de '
                          '${formatearDinero(saldo.limite ?? 0)}',
                          style: const TextStyle(color: AppColores.tintaSuave),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${saldo.porcentaje ?? 0} %',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              BarraLimite(proporcion: saldo.proporcion, nivel: nivel),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  disponible >= 0
                      ? 'Disponible: ${formatearDinero(disponible)}'
                      : 'Te pasaste por ${formatearDinero(-disponible)}',
                  style: TextStyle(
                    fontSize: 13,
                    color: disponible >= 0 ? AppColores.tintaSuave : color,
                    fontWeight: disponible >= 0
                        ? FontWeight.normal
                        : FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Definir, cambiar o quitar el límite mensual de una categoría (CU13).
/// Devuelve el mensaje de éxito o null si se canceló.
class _FormularioLimite extends StatefulWidget {
  const _FormularioLimite({
    required this.controller,
    required this.categorias,
    this.saldo,
  });

  final ResumenController controller;
  final List<Categoria> categorias;

  /// Categoría con límite que se edita; nula para definir uno nuevo.
  final SaldoCategoria? saldo;

  @override
  State<_FormularioLimite> createState() => _FormularioLimiteState();
}

class _FormularioLimiteState extends State<_FormularioLimite> {
  final _formulario = GlobalKey<FormState>();
  late int? _categoriaId = widget.saldo?.categoriaId;
  late final _monto = TextEditingController(
    text: widget.saldo?.limite == null
        ? ''
        : widget.saldo!.limite!.toStringAsFixed(2).replaceAll('.', ','),
  );
  bool _ocupado = false;
  String? _error;

  bool get _editando => widget.saldo != null;

  /// Al definir uno nuevo solo se ofrecen categorías sin límite este mes.
  /// Se calcula una vez: al guardar, la categoría elegida pasa a tener
  /// límite y no debe desaparecer del formulario antes de cerrarlo.
  late final List<Categoria> _opciones = _editando
      ? widget.categorias.where((c) => c.id == _categoriaId).toList()
      : widget.categorias
            .where((c) => widget.controller.limiteDe(c.id) == null)
            .toList();

  @override
  void dispose() {
    _monto.dispose();
    super.dispose();
  }

  Future<void> _ejecutar(Future<String> Function() accion) async {
    setState(() {
      _ocupado = true;
      _error = null;
    });
    try {
      final mensaje = await accion();
      if (mounted) Navigator.pop(context, mensaje);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.mensaje);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  void _guardar() {
    if (_ocupado || !_formulario.currentState!.validate()) return;
    final categoriaId = _categoriaId!;
    final monto = double.parse(_monto.text.trim().replaceAll(',', '.'));
    _ejecutar(() async {
      await widget.controller.guardarLimite(categoriaId, monto);
      return 'Límite guardado.';
    });
  }

  void _quitar() {
    if (_ocupado) return;
    final categoriaId = _categoriaId!;
    _ejecutar(() async {
      await widget.controller.quitarLimite(categoriaId);
      return 'Límite quitado.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final opciones = _opciones;
    return PopScope(
      canPop: !_ocupado,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            0,
            24,
            24 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Form(
            key: _formulario,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _editando ? 'Cambiar límite' : 'Definir límite',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColores.tinta,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Cuánto quieres gastar como máximo en '
                  '${mesYAnio(widget.controller.mes)}. Te avisamos al llegar al '
                  '80 % y si lo superas.',
                  style: const TextStyle(color: AppColores.tintaSuave),
                ),
                const SizedBox(height: 20),
                if (!_editando && opciones.isEmpty)
                  const MensajeBanner.info(
                    'Todas tus categorías ya tienen un límite este mes.',
                  )
                else ...[
                  DropdownButtonFormField<int>(
                    initialValue: _categoriaId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Categoría'),
                    items: [
                      for (final categoria in opciones)
                        DropdownMenuItem(
                          value: categoria.id,
                          child: Row(
                            children: [
                              Icon(
                                iconoDe(categoria),
                                size: 20,
                                color: AppColores.acento,
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  categoria.nombre,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    onChanged: _editando || _ocupado
                        ? null
                        : (valor) => setState(() => _categoriaId = valor),
                    validator: (valor) =>
                        valor == null ? 'Elige una categoría.' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _monto,
                    enabled: !_ocupado,
                    autofocus: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Límite mensual',
                      prefixText: '\$ ',
                    ),
                    validator: Validadores.limite,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    MensajeBanner.error(_error!),
                  ],
                  const SizedBox(height: 20),
                  BotonPrincipal(
                    texto: 'Guardar límite',
                    icono: Icons.check_rounded,
                    cargando: _ocupado,
                    alPresionar: _guardar,
                  ),
                  if (_editando) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: AppColores.error,
                      ),
                      onPressed: _ocupado ? null : _quitar,
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Quitar límite'),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
