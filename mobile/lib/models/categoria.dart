class Categoria {
  final int id;
  final String nombre;
  final bool predefinida;
  final String estado;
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
    estado: json['estado'] as String,
  );
  bool get activa => estado == 'ACTIVA';
  bool get editable => activa && !predefinida;
}
