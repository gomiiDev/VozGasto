import '../utils/texto.dart';

enum EstadoCategoria {
  activa('ACTIVA'),
  eliminada('ELIMINADA');

  const EstadoCategoria(this.valor);
  final String valor;

  static EstadoCategoria desde(String valor) => values.firstWhere(
    (estado) => estado.valor == valor,
    orElse: () =>
        throw FormatException('Estado de categoría desconocido: $valor'),
  );
}

class Categoria {
  final int id;
  final String nombre;
  final bool predefinida;
  final EstadoCategoria estado;

  const Categoria({
    required this.id,
    required this.nombre,
    required this.predefinida,
    required this.estado,
  });

  factory Categoria.fromJson(Map<String, dynamic> json) => Categoria(
    id: json['id'] as int,
    nombre: json['nombre'] as String,
    predefinida: json['predefinida'] as bool,
    estado: EstadoCategoria.desde(json['estado'] as String),
  );

  bool get activa => estado == EstadoCategoria.activa;

  /// RN4: solo las categorías personales y activas se pueden modificar.
  bool get editable => activa && !predefinida;

  /// Nombre comparable (sin tildes ni mayúsculas) para búsquedas.
  String get clave => normalizarTexto(nombre);
}
