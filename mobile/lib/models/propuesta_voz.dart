import 'movimiento.dart';

/// Datos para abrir el formulario ya lleno. A diferencia de
/// [MovimientoDatos], pueden faltar el monto, la categoría o la fuente.
class MovimientoBorrador {
  final TipoMovimiento tipo;
  final double? monto;
  final DateTime fecha;
  final int? categoriaId;
  final String? fuente;
  final String? descripcion;
  final OrigenMovimiento origen;

  /// Explica por qué se abrió el formulario; nulo si no hace falta.
  final String? aviso;

  const MovimientoBorrador({
    required this.tipo,
    required this.fecha,
    this.monto,
    this.categoriaId,
    this.fuente,
    this.descripcion,
    this.origen = OrigenMovimiento.manual,
    this.aviso,
  });

  /// Plan B cuando falla la voz (RNF7): conserva el texto reconocido, sea
  /// como descripción del gasto o como fuente del ingreso.
  factory MovimientoBorrador.conTexto(String texto, {required DateTime hoy}) {
    final limpio = texto.trim();
    return MovimientoBorrador(
      tipo: TipoMovimiento.gasto,
      fecha: hoy,
      descripcion: _recortar(limpio, 80),
      fuente: _recortar(limpio, 60),
      aviso: limpio.isEmpty
          ? 'El servicio de voz no respondió. Escribe el movimiento.'
          : 'El servicio de voz no respondió. Conservamos lo que dijiste: '
                'completa lo que falta.',
    );
  }

  static String? _recortar(String texto, int maximo) => texto.isEmpty
      ? null
      : texto.length <= maximo
      ? texto
      : texto.substring(0, maximo).trimRight();

  /// Listo para guardar, o nulo si falta algún dato obligatorio.
  MovimientoDatos? get datos {
    final monto = this.monto;
    final esGasto = tipo == TipoMovimiento.gasto;
    if (monto == null || (esGasto ? categoriaId : fuente) == null) return null;
    return MovimientoDatos(
      tipo: tipo,
      monto: monto,
      fecha: fecha,
      categoriaId: esGasto ? categoriaId : null,
      fuente: esGasto ? null : fuente,
      descripcion: esGasto ? descripcion : null,
      origen: origen,
    );
  }
}

/// Dato de la frase que hay que revisar antes de confirmar.
class AvisoVoz {
  static const sinMonto = 'SIN_MONTO';

  final String codigo;
  final String mensaje;

  const AvisoVoz(this.codigo, this.mensaje);

  factory AvisoVoz.fromJson(Map<String, dynamic> json) =>
      AvisoVoz(json['codigo'] as String, json['mensaje'] as String);
}

/// Lo que el servidor entendió de la frase. No se guarda hasta que la
/// persona lo confirme (RN3).
class PropuestaVoz {
  final String texto;
  final MovimientoBorrador borrador;
  final List<AvisoVoz> avisos;

  const PropuestaVoz({
    required this.texto,
    required this.borrador,
    this.avisos = const [],
  });

  factory PropuestaVoz.fromJson(Map<String, dynamic> json) => PropuestaVoz(
    texto: json['texto'] as String,
    borrador: MovimientoBorrador(
      tipo: TipoMovimiento.desde(json['tipo'] as String),
      monto: (json['monto'] as num?)?.toDouble(),
      fecha: DateTime.parse(json['fecha'] as String),
      categoriaId: json['categoria_id'] as int?,
      fuente: json['fuente'] as String?,
      descripcion: json['descripcion'] as String?,
      origen: OrigenMovimiento.voz,
    ),
    avisos: [
      for (final aviso in json['avisos'] as List)
        AvisoVoz.fromJson(aviso as Map<String, dynamic>),
    ],
  );

  AvisoVoz? get sinMonto =>
      avisos.where((a) => a.codigo == AvisoVoz.sinMonto).firstOrNull;

  /// Con avisos pendientes hay que corregir primero (CU10 4d).
  bool get puedeConfirmar => avisos.isEmpty && borrador.datos != null;

  /// La misma frase con los datos que la persona corrigió (CU10 5a).
  PropuestaVoz corregida(MovimientoDatos datos) => PropuestaVoz(
    texto: texto,
    borrador: MovimientoBorrador(
      tipo: datos.tipo,
      monto: datos.monto,
      fecha: datos.fecha,
      categoriaId: datos.categoriaId,
      fuente: datos.fuente,
      descripcion: datos.descripcion,
      origen: OrigenMovimiento.voz,
    ),
  );
}
