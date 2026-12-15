/// RF14: el servidor marca la alerta al 80 % y el exceso al superar el límite.
enum NivelLimite {
  normal('NORMAL'),
  alerta('ALERTA'),
  excedido('EXCEDIDO');

  const NivelLimite(this.valor);
  final String valor;

  static NivelLimite? desde(String? valor) => valor == null
      ? null
      : values.firstWhere(
          (nivel) => nivel.valor == valor,
          orElse: () => throw FormatException('Nivel desconocido: $valor'),
        );
}

/// Límite mensual de una categoría (RF12, CU13).
class Limite {
  final int id;
  final int categoriaId;
  final String categoria;
  final int anio;
  final int mes;
  final double monto;

  const Limite({
    required this.id,
    required this.categoriaId,
    required this.categoria,
    required this.anio,
    required this.mes,
    required this.monto,
  });

  factory Limite.fromJson(Map<String, dynamic> json) => Limite(
    id: json['id'] as int,
    categoriaId: json['categoria_id'] as int,
    categoria: json['categoria'] as String,
    anio: json['anio'] as int,
    mes: json['mes'] as int,
    monto: (json['monto_limite'] as num).toDouble(),
  );
}

/// Gasto del mes en una categoría y, si tiene límite, su disponible (RF13).
class SaldoCategoria {
  final int categoriaId;
  final String categoria;
  final double gastado;
  final int? limiteId;
  final double? limite;
  final double? disponible;
  final int? porcentaje;
  final NivelLimite? nivel;

  const SaldoCategoria({
    required this.categoriaId,
    required this.categoria,
    required this.gastado,
    this.limiteId,
    this.limite,
    this.disponible,
    this.porcentaje,
    this.nivel,
  });

  factory SaldoCategoria.fromJson(Map<String, dynamic> json) => SaldoCategoria(
    categoriaId: json['categoria_id'] as int,
    categoria: json['categoria'] as String,
    gastado: (json['gastado'] as num).toDouble(),
    limiteId: json['limite_id'] as int?,
    limite: (json['limite'] as num?)?.toDouble(),
    disponible: (json['disponible'] as num?)?.toDouble(),
    porcentaje: json['porcentaje'] as int?,
    nivel: NivelLimite.desde(json['nivel'] as String?),
  );

  bool get tieneLimite => limiteId != null;

  /// Avance de 0 en adelante; puede pasar de 1 si se excedió.
  double get proporcion =>
      (limite == null || limite! <= 0) ? 0 : gastado / limite!;
}

/// Saldo del mes: el presupuesto son los ingresos del mes (RN2).
class ResumenMes {
  final int anio;
  final int mes;
  final double ingresos;
  final double gastos;
  final double disponible;
  final int? porcentajeUsado;
  final List<SaldoCategoria> categorias;

  const ResumenMes({
    required this.anio,
    required this.mes,
    required this.ingresos,
    required this.gastos,
    required this.disponible,
    required this.porcentajeUsado,
    required this.categorias,
  });

  factory ResumenMes.fromJson(Map<String, dynamic> json) => ResumenMes(
    anio: json['anio'] as int,
    mes: json['mes'] as int,
    ingresos: (json['ingresos'] as num).toDouble(),
    gastos: (json['gastos'] as num).toDouble(),
    disponible: (json['disponible'] as num).toDouble(),
    porcentajeUsado: json['porcentaje_usado'] as int?,
    categorias: List.unmodifiable(
      (json['categorias'] as List).map(
        (c) => SaldoCategoria.fromJson(c as Map<String, dynamic>),
      ),
    ),
  );

  /// Avance del gasto sobre los ingresos del mes.
  double get proporcion =>
      ingresos <= 0 ? (gastos > 0 ? 1 : 0) : gastos / ingresos;

  /// Nivel general para colorear la barra del saldo.
  NivelLimite get nivel => gastos > ingresos
      ? NivelLimite.excedido
      : (ingresos > 0 && gastos >= ingresos * 0.8)
      ? NivelLimite.alerta
      : NivelLimite.normal;

  List<SaldoCategoria> get conLimite =>
      categorias.where((c) => c.tieneLimite).toList(growable: false);

  List<SaldoCategoria> get conAviso => categorias
      .where(
        (c) => c.nivel == NivelLimite.alerta || c.nivel == NivelLimite.excedido,
      )
      .toList(growable: false);

  /// Gasto por categoría de mayor a menor (CU17).
  List<SaldoCategoria> get porGasto =>
      categorias.where((c) => c.gastado > 0).toList()
        ..sort((a, b) => b.gastado.compareTo(a.gastado));
}
