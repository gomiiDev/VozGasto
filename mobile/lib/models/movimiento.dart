enum TipoMovimiento {
  gasto('GASTO', 'Gasto'),
  ingreso('INGRESO', 'Ingreso');

  const TipoMovimiento(this.valor, this.etiqueta);
  final String valor;
  final String etiqueta;

  static TipoMovimiento desde(String valor) => values.firstWhere(
    (tipo) => tipo.valor == valor,
    orElse: () =>
        throw FormatException('Tipo de movimiento desconocido: $valor'),
  );
}

enum OrigenMovimiento {
  manual('MANUAL'),
  voz('VOZ');

  const OrigenMovimiento(this.valor);
  final String valor;

  static OrigenMovimiento desde(String valor) => values.firstWhere(
    (origen) => origen.valor == valor,
    orElse: () => throw FormatException('Origen desconocido: $valor'),
  );
}

/// Fecha sin hora en el formato de la API: `2026-12-15`.
String fechaApi(DateTime fecha) =>
    '${fecha.year.toString().padLeft(4, '0')}-'
    '${fecha.month.toString().padLeft(2, '0')}-'
    '${fecha.day.toString().padLeft(2, '0')}';

/// Ingreso (RF3: monto, fuente y fecha) o gasto (RF4: monto, categoría,
/// fecha y descripción opcional).
class Movimiento {
  final int id;
  final TipoMovimiento tipo;
  final double monto;
  final DateTime fecha;
  final int? categoriaId;
  final String? categoria;
  final String? fuente;
  final String? descripcion;
  final OrigenMovimiento origen;

  const Movimiento({
    required this.id,
    required this.tipo,
    required this.monto,
    required this.fecha,
    this.categoriaId,
    this.categoria,
    this.fuente,
    this.descripcion,
    this.origen = OrigenMovimiento.manual,
  });

  factory Movimiento.fromJson(Map<String, dynamic> json) => Movimiento(
    id: json['id'] as int,
    tipo: TipoMovimiento.desde(json['tipo'] as String),
    monto: (json['monto'] as num).toDouble(),
    fecha: DateTime.parse(json['fecha'] as String),
    categoriaId: json['categoria_id'] as int?,
    categoria: json['categoria'] as String?,
    fuente: json['fuente'] as String?,
    descripcion: json['descripcion'] as String?,
    origen: OrigenMovimiento.desde(json['origen'] as String),
  );

  bool get esGasto => tipo == TipoMovimiento.gasto;
  bool get porVoz => origen == OrigenMovimiento.voz;
  double get montoConSigno => esGasto ? -monto : monto;

  /// Texto principal en listas: la fuente del ingreso o la descripción del
  /// gasto (si no tiene, su categoría).
  String get titulo => esGasto
      ? (descripcion ?? categoria ?? TipoMovimiento.gasto.etiqueta)
      : (fuente ?? TipoMovimiento.ingreso.etiqueta);

  /// Datos para editarlo con los mismos valores.
  MovimientoDatos get datos => MovimientoDatos(
    tipo: tipo,
    monto: monto,
    fecha: fecha,
    categoriaId: categoriaId,
    fuente: fuente,
    descripcion: descripcion,
    origen: origen,
  );
}

/// Lo que se envía para registrar o editar un movimiento.
class MovimientoDatos {
  final TipoMovimiento tipo;
  final double monto;
  final DateTime fecha;
  final int? categoriaId;
  final String? fuente;
  final String? descripcion;
  final OrigenMovimiento origen;

  const MovimientoDatos({
    required this.tipo,
    required this.monto,
    required this.fecha,
    this.categoriaId,
    this.fuente,
    this.descripcion,
    this.origen = OrigenMovimiento.manual,
  });

  Map<String, Object?> toJson() {
    final esGasto = tipo == TipoMovimiento.gasto;
    final texto = descripcion?.trim();
    return {
      'tipo': tipo.valor,
      // Redondeado a centavos (RN1) para no enviar errores de punto flotante.
      'monto': double.parse(monto.toStringAsFixed(2)),
      'fecha': fechaApi(fecha),
      if (esGasto) 'categoria_id': categoriaId,
      if (!esGasto) 'fuente': fuente?.trim(),
      if (esGasto && texto != null && texto.isNotEmpty) 'descripcion': texto,
      'origen': origen.valor,
    };
  }
}
