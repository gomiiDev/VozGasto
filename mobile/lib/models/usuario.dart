/// Permisos que asigna el servidor. El cliente solo los consulta.
abstract final class Permisos {
  static const cuentaLeer = 'cuenta:leer';
  static const cuentaEditar = 'cuenta:editar';
  static const categoriasLeer = 'categorias:leer';
  static const categoriasEscribir = 'categorias:escribir';
  static const movimientosLeer = 'movimientos:leer';
  static const movimientosEscribir = 'movimientos:escribir';
  static const presupuestoLeer = 'presupuesto:leer';
  static const presupuestoEscribir = 'presupuesto:escribir';
}

class Usuario {
  final int id;
  final String nombre;
  final String correo;
  final String rol;
  final List<String> permisos;

  const Usuario({
    required this.id,
    required this.nombre,
    required this.correo,
    required this.rol,
    required this.permisos,
  });

  factory Usuario.fromJson(Map<String, dynamic> json) => Usuario(
    id: json['id'] as int,
    nombre: json['nombre'] as String,
    correo: json['correo'] as String,
    rol: json['rol'] as String,
    permisos: List.unmodifiable(
      (json['permisos'] as List).map((permiso) => permiso as String),
    ),
  );

  bool puede(String permiso) => permisos.contains(permiso);

  /// Hasta dos iniciales para el avatar.
  String get iniciales {
    final partes = nombre
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty);
    final letras = partes.take(2).map((p) => p.substring(0, 1).toUpperCase());
    return letras.isEmpty ? '?' : letras.join();
  }
}
