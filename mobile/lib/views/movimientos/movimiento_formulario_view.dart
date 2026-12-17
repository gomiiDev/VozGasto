import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/categoria.dart';
import '../../models/movimiento.dart';
import '../../models/propuesta_voz.dart';
import '../../services/api_exception.dart';
import '../../utils/formato.dart';
import '../../utils/validadores.dart';
import '../categorias/icono_categoria.dart';
import '../comun/boton_principal.dart';
import '../comun/mensaje_banner.dart';
import '../tema/app_tema.dart';

/// Abre el registro de un ingreso (CU06) o un gasto (CU07), o la edición de
/// un movimiento (CU08) si se pasa [movimiento]. [alGuardar] hace la
/// petición; si lanza [ApiException], el error se muestra en el formulario.
/// Con [borrador] el formulario nuevo se abre con los datos dictados (CU10).
/// Devuelve verdadero si se guardó.
Future<bool> abrirFormularioMovimiento(
  BuildContext context, {
  required List<Categoria> categorias,
  required Future<void> Function(MovimientoDatos datos) alGuardar,
  TipoMovimiento tipo = TipoMovimiento.gasto,
  Movimiento? movimiento,
  MovimientoBorrador? borrador,
  String? textoGuardar,
}) async =>
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => MovimientoFormularioView(
          categorias: categorias,
          alGuardar: alGuardar,
          tipoInicial: movimiento?.tipo ?? borrador?.tipo ?? tipo,
          movimiento: movimiento,
          borrador: borrador,
          textoGuardar: textoGuardar,
        ),
      ),
    ) ??
    false;

class MovimientoFormularioView extends StatefulWidget {
  const MovimientoFormularioView({
    super.key,
    required this.categorias,
    required this.alGuardar,
    this.tipoInicial = TipoMovimiento.gasto,
    this.movimiento,
    this.borrador,
    this.textoGuardar,
  });

  /// Categorías activas que se ofrecen para un gasto.
  final List<Categoria> categorias;
  final Future<void> Function(MovimientoDatos datos) alGuardar;
  final TipoMovimiento tipoInicial;

  /// Movimiento a editar; nulo para registrar uno nuevo.
  final Movimiento? movimiento;

  /// Datos iniciales de un movimiento nuevo dictado; nulo si se escribe todo.
  final MovimientoBorrador? borrador;

  /// Texto del botón; si es nulo, depende del tipo de movimiento.
  final String? textoGuardar;

  @override
  State<MovimientoFormularioView> createState() =>
      _MovimientoFormularioViewState();
}

class _MovimientoFormularioViewState extends State<MovimientoFormularioView> {
  final _formulario = GlobalKey<FormState>();
  late TipoMovimiento _tipo = widget.tipoInicial;
  late int? _categoriaId = _categoriaInicial();
  late final _monto = TextEditingController(text: _montoInicial());
  late final _descripcion = TextEditingController(
    text: widget.movimiento?.descripcion ?? widget.borrador?.descripcion ?? '',
  );
  late final _fuente = TextEditingController(
    text: widget.movimiento?.fuente ?? widget.borrador?.fuente ?? '',
  );
  late DateTime _fecha =
      widget.movimiento?.fecha ?? widget.borrador?.fecha ?? DateTime.now();
  bool _ocupado = false;
  String? _error;

  bool get _esGasto => _tipo == TipoMovimiento.gasto;
  bool get _editando => widget.movimiento != null;

  /// La categoría actual solo se preselecciona si sigue disponible.
  int? _categoriaInicial() {
    final id = widget.movimiento?.categoriaId ?? widget.borrador?.categoriaId;
    return widget.categorias.any((c) => c.id == id) ? id : null;
  }

  String _montoInicial() {
    final monto = widget.movimiento?.monto ?? widget.borrador?.monto;
    return monto?.toStringAsFixed(2).replaceAll('.', ',') ?? '';
  }

  @override
  void dispose() {
    _monto.dispose();
    _descripcion.dispose();
    _fuente.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final elegida = await showDatePicker(
      context: context,
      initialDate: _fecha.isAfter(hoy) ? hoy : _fecha,
      firstDate: DateTime(hoy.year - 1),
      // RN1: no se aceptan fechas futuras.
      lastDate: hoy,
      helpText: 'Fecha del movimiento',
    );
    if (elegida != null) setState(() => _fecha = elegida);
  }

  Future<void> _guardar() async {
    if (_ocupado || !_formulario.currentState!.validate()) return;
    final datos = MovimientoDatos(
      tipo: _tipo,
      monto: double.parse(_monto.text.trim().replaceAll(',', '.')),
      fecha: _fecha,
      categoriaId: _esGasto ? _categoriaId : null,
      fuente: _esGasto ? null : _fuente.text,
      descripcion: _esGasto ? _descripcion.text : null,
      origen:
          widget.movimiento?.origen ??
          widget.borrador?.origen ??
          OrigenMovimiento.manual,
    );
    setState(() {
      _ocupado = true;
      _error = null;
    });
    try {
      await widget.alGuardar(datos);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.mensaje);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  String get _titulo {
    final accion = _editando ? 'Editar' : 'Nuevo';
    return '$accion ${_esGasto ? 'gasto' : 'ingreso'}';
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_ocupado,
    child: Scaffold(
      appBar: AppBar(title: Text(_titulo)),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              key: _formulario,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  if (widget.borrador?.aviso case final aviso?) ...[
                    MensajeBanner.info(aviso),
                    const SizedBox(height: 16),
                  ],
                  SegmentedButton<TipoMovimiento>(
                    segments: const [
                      ButtonSegment(
                        value: TipoMovimiento.gasto,
                        icon: Icon(Icons.north_east_rounded),
                        label: Text('Gasto'),
                      ),
                      ButtonSegment(
                        value: TipoMovimiento.ingreso,
                        icon: Icon(Icons.south_west_rounded),
                        label: Text('Ingreso'),
                      ),
                    ],
                    selected: {_tipo},
                    onSelectionChanged: _ocupado
                        ? null
                        : (seleccion) =>
                              setState(() => _tipo = seleccion.first),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _monto,
                    enabled: !_ocupado,
                    autofocus: !_editando,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColores.tinta,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Monto',
                      prefixText: '\$ ',
                      hintText: '0,00',
                    ),
                    validator: Validadores.monto,
                  ),
                  const SizedBox(height: 16),
                  if (_esGasto) ...[
                    // RF4: el gasto lleva categoría y descripción opcional.
                    DropdownButtonFormField<int>(
                      initialValue: _categoriaId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Categoría'),
                      items: [
                        for (final categoria in widget.categorias)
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
                      onChanged: _ocupado
                          ? null
                          : (valor) => setState(() => _categoriaId = valor),
                      validator: (valor) =>
                          valor == null ? 'Elige una categoría.' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _descripcion,
                      enabled: !_ocupado,
                      maxLength: 80,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Descripción (opcional)',
                        hintText: 'Ej.: Almuerzo',
                      ),
                    ),
                  ] else
                    // RF3: el ingreso lleva su fuente.
                    TextFormField(
                      controller: _fuente,
                      enabled: !_ocupado,
                      maxLength: 60,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Fuente',
                        hintText: 'Ej.: Sueldo, beca',
                      ),
                      validator: Validadores.fuente,
                    ),
                  const SizedBox(height: 8),
                  Material(
                    color: AppColores.superficie,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: Color(0xFFD5DDE3)),
                    ),
                    child: ListTile(
                      enabled: !_ocupado,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      leading: const Icon(
                        Icons.event_outlined,
                        color: AppColores.acento,
                      ),
                      title: const Text('Fecha'),
                      subtitle: Text(fechaRelativa(_fecha)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _elegirFecha,
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    MensajeBanner.error(_error!),
                  ],
                  const SizedBox(height: 24),
                  BotonPrincipal(
                    texto:
                        widget.textoGuardar ??
                        (_editando
                            ? 'Guardar cambios'
                            : (_esGasto ? 'Guardar gasto' : 'Guardar ingreso')),
                    icono: Icons.check_rounded,
                    cargando: _ocupado,
                    alPresionar: _guardar,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
