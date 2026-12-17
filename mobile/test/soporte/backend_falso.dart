import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Backend en memoria que imita el contrato de la API real (docs/07).
class BackendFalso {
  BackendFalso() {
    for (final nombre in _predefinidas) {
      _categorias.add(_Categoria(++_ids, nombre, null));
    }
  }

  static const _predefinidas = [
    'Alimentación',
    'Transporte',
    'Vivienda',
    'Servicios',
    'Entretenimiento',
    'Salud',
    'Educación',
    'Otros',
  ];

  final _usuarios = <String, _Usuario>{};
  final _categorias = <_Categoria>[];
  final _movimientos = <_Movimiento>[];
  final _limites = <_Limite>[];
  final _accessTokens = <String, String>{};
  final _refreshTokens = <String, String>{};
  int _ids = 0;
  int _tokens = 0;

  /// Rutas recibidas, por ejemplo «POST /api/auth/login».
  final peticiones = <String>[];

  /// Host y puerto de cada petición, para comprobar a qué servidor llegó.
  final servidores = <String>[];
  bool sinRed = false;
  bool errorInterno = false;

  /// Cuánto tarda en interpretar una frase dictada.
  Duration demoraVoz = Duration.zero;
  final _propuestas = <String, Map<String, Object?>>{};

  /// Define qué entiende el servidor de una frase (las reglas reales se
  /// prueban en el backend).
  void entender(
    String frase, {
    double? monto,
    String? categoria,
    String? fuente,
    String? descripcion,
    DateTime? fecha,
    Map<String, String> avisos = const {},
  }) => _propuestas[frase] = {
    'texto': frase,
    'tipo': categoria == null ? 'INGRESO' : 'GASTO',
    'monto': monto,
    'fecha': _fecha(fecha ?? DateTime.now()),
    'categoria_id': categoria == null ? null : idCategoria(categoria),
    'categoria': categoria,
    'fuente': fuente,
    'descripcion': descripcion,
    'avisos': [
      for (final MapEntry(:key, :value) in avisos.entries)
        {'codigo': key, 'mensaje': value},
    ],
  };

  late final http.Client cliente = MockClient(_responder);

  int get renovaciones =>
      peticiones.where((p) => p.endsWith('/refresh')).length;

  void crearCuenta(String correo, String contrasena, {String nombre = 'Ana'}) =>
      _usuarios[correo] = _Usuario(++_ids, nombre, correo, contrasena);

  void agregarCategoria(String correo, String nombre) =>
      _categorias.add(_Categoria(++_ids, nombre, correo));

  int idCategoria(String nombre) =>
      _categorias.firstWhere((c) => c.nombre == nombre).id;

  /// Agrega un gasto (con [categoria]) o un ingreso (con [fuente]).
  void agregarMovimiento(
    String correo, {
    required double monto,
    String? categoria,
    String? fuente,
    String? descripcion,
    DateTime? fecha,
  }) {
    final hoy = DateTime.now();
    _movimientos.add(
      _Movimiento(
        id: ++_ids,
        duenio: correo,
        tipo: categoria == null ? 'INGRESO' : 'GASTO',
        monto: monto,
        fecha: fecha ?? DateTime(hoy.year, hoy.month, hoy.day),
        categoria: categoria == null
            ? null
            : _categorias.firstWhere((c) => c.nombre == categoria),
        fuente: fuente,
        descripcion: descripcion,
      ),
    );
  }

  void agregarLimite(String correo, String categoria, double monto) {
    final hoy = DateTime.now();
    _limites.add(
      _Limite(
        ++_ids,
        correo,
        _categorias.firstWhere((c) => c.nombre == categoria),
        hoy.year,
        hoy.month,
        monto,
      ),
    );
  }

  int get totalMovimientos => _movimientos.length;

  /// Simula que todos los access tokens caducaron.
  void caducarAccessTokens() => _accessTokens.clear();

  /// Simula la revocación de todas las sesiones en el servidor.
  void revocarSesiones() {
    _accessTokens.clear();
    _refreshTokens.clear();
  }

  Future<http.Response> _responder(http.Request peticion) async {
    if (sinRed) throw http.ClientException('Sin red', peticion.url);
    final ruta = peticion.url.path;
    servidores.add(peticion.url.authority);
    peticiones.add('${peticion.method} $ruta');
    if (errorInterno) return _problema(500, 'Ocurrió un error inesperado');
    final cuerpo = peticion.body.isEmpty
        ? const <String, dynamic>{}
        : jsonDecode(peticion.body) as Map<String, dynamic>;

    switch ((peticion.method, ruta)) {
      case ('POST', '/api/auth/registro'):
        final correo = (cuerpo['correo'] as String).toLowerCase();
        if (_usuarios.containsKey(correo)) {
          return _problema(409, 'Este correo ya tiene una cuenta');
        }
        crearCuenta(
          correo,
          cuerpo['contrasena'] as String,
          nombre: cuerpo['nombre'] as String,
        );
        return _json(201, _sesion(correo));
      case ('POST', '/api/auth/login'):
        final usuario = _usuarios[(cuerpo['correo'] as String).toLowerCase()];
        if (usuario == null || usuario.contrasena != cuerpo['contrasena']) {
          return _problema(401, 'Correo o contraseña incorrectos');
        }
        return _json(200, _sesion(usuario.correo));
      case ('POST', '/api/auth/refresh'):
        final correo = _refreshTokens.remove(cuerpo['refresh_token']);
        if (correo == null) {
          return _problema(401, 'La sesión no es válida o ha expirado');
        }
        return _json(200, _sesion(correo));
    }

    final correo =
        _accessTokens[peticion.headers['Authorization']?.replaceFirst(
          'Bearer ',
          '',
        )];
    final usuario = _usuarios[correo];
    if (usuario == null) {
      return _problema(401, 'La sesión no es válida o ha expirado');
    }

    switch ((peticion.method, ruta)) {
      case ('POST', '/api/auth/logout'):
        _cerrarSesiones(usuario.correo);
        return http.Response('', 204);
      case ('GET', '/api/auth/me'):
        return _json(200, usuario.json);
      case ('PATCH', '/api/auth/me'):
        usuario.nombre = cuerpo['nombre'] as String;
        return _json(200, usuario.json);
      case ('PUT', '/api/auth/contrasena'):
        if (cuerpo['contrasena_actual'] != usuario.contrasena) {
          return _problema(401, 'La contraseña actual es incorrecta');
        }
        usuario.contrasena = cuerpo['contrasena_nueva'] as String;
        _cerrarSesiones(usuario.correo);
        return http.Response('', 204);
      case ('POST', '/api/voz/interpretar'):
        if (demoraVoz > Duration.zero) await Future<void>.delayed(demoraVoz);
        final propuesta = _propuestas[cuerpo['texto']];
        return propuesta == null
            ? _problema(400, 'Los datos enviados no son válidos')
            : _json(200, propuesta);
      case ('GET', '/api/categorias'):
        return _json(200, [
          for (final c in _categorias)
            if (c.duenio == null || c.duenio == usuario.correo) c.json,
        ]);
      case ('POST', '/api/categorias'):
        final nombre = cuerpo['nombre'] as String;
        if (_duplicada(nombre, usuario.correo)) {
          return _problema(409, 'Ya existe esa categoría');
        }
        final categoria = _Categoria(++_ids, nombre, usuario.correo);
        _categorias.add(categoria);
        return _json(201, categoria.json);
    }

    if (ruta.startsWith('/api/movimientos') ||
        ruta.startsWith('/api/limites') ||
        ruta == '/api/presupuesto') {
      return _finanzas(peticion, ruta, cuerpo, usuario.correo);
    }

    final partes = ruta.split('/');
    final categoria = partes.length >= 4
        ? _categorias.where((c) => '${c.id}' == partes[3]).firstOrNull
        : null;
    if (categoria == null ||
        (categoria.duenio != null && categoria.duenio != usuario.correo)) {
      return _problema(404, 'No existe la categoría');
    }
    if (categoria.duenio == null) {
      return _problema(
        409,
        'Las categorías predefinidas no se pueden modificar ni eliminar',
      );
    }
    if (peticion.method == 'PUT') {
      categoria.nombre = cuerpo['nombre'] as String;
      return _json(200, categoria.json);
    }
    if (peticion.method == 'PATCH' && ruta.endsWith('/baja')) {
      categoria.estado = 'ELIMINADA';
      // RN4: sus gastos pasan a «Otros»; RN8: sus límites se retiran.
      final otros = _categorias.firstWhere((c) => c.nombre == 'Otros');
      for (final m in _movimientos.where((m) => m.categoria == categoria)) {
        m.categoria = otros;
      }
      _limites.removeWhere((l) => l.categoria == categoria);
      return _json(200, categoria.json);
    }
    return _problema(404, 'Not Found');
  }

  http.Response _finanzas(
    http.Request peticion,
    String ruta,
    Map<String, dynamic> cuerpo,
    String correo,
  ) {
    final hoy = DateTime.now();
    final consulta = peticion.url.queryParameters;
    final anio = int.tryParse(consulta['anio'] ?? '') ?? hoy.year;
    final mes = int.tryParse(consulta['mes'] ?? '') ?? hoy.month;
    final id = int.tryParse(ruta.split('/').last);
    bool delMes(DateTime f) => f.year == anio && f.month == mes;
    final propios = _movimientos.where((m) => m.duenio == correo);

    switch ((peticion.method, ruta)) {
      case ('GET', '/api/movimientos'):
        final tipo = consulta['tipo'];
        final categoriaId = int.tryParse(consulta['categoria_id'] ?? '');
        final lista =
            propios
                .where(
                  (m) =>
                      delMes(m.fecha) &&
                      (tipo == null || m.tipo == tipo) &&
                      (categoriaId == null || m.categoria?.id == categoriaId),
                )
                .toList()
              ..sort((a, b) {
                final porFecha = b.fecha.compareTo(a.fecha);
                return porFecha != 0 ? porFecha : b.id.compareTo(a.id);
              });
        return _json(200, [for (final m in lista) m.json]);
      case ('POST', '/api/movimientos'):
        final categoria = _categoriaDe(cuerpo, correo);
        if (cuerpo['tipo'] == 'GASTO' && categoria == null) {
          return _problema(404, 'No existe la categoría');
        }
        final movimiento = _Movimiento(id: ++_ids, duenio: correo)
          ..aplicar(cuerpo, categoria);
        _movimientos.add(movimiento);
        return _json(201, movimiento.json);
      case ('GET', '/api/presupuesto'):
        return _json(200, _resumen(correo, anio, mes));
      case ('GET', '/api/limites'):
        return _json(200, [
          for (final l in _limites)
            if (l.duenio == correo && l.anio == anio && l.mes == mes) l.json,
        ]);
      case ('POST', '/api/limites'):
        final categoria = _categoriaDe(cuerpo, correo);
        if (categoria == null) return _problema(404, 'No existe la categoría');
        final repetido = _limites.any(
          (l) =>
              l.duenio == correo &&
              l.categoria == categoria &&
              l.anio == cuerpo['anio'] &&
              l.mes == cuerpo['mes'],
        );
        if (repetido) {
          return _problema(409, 'Esa categoría ya tiene un límite en ese mes');
        }
        final limite = _Limite(
          ++_ids,
          correo,
          categoria,
          cuerpo['anio'] as int,
          cuerpo['mes'] as int,
          (cuerpo['monto_limite'] as num).toDouble(),
        );
        _limites.add(limite);
        return _json(201, limite.json);
    }

    if (ruta.startsWith('/api/movimientos/')) {
      final movimiento = propios.where((m) => m.id == id).firstOrNull;
      if (movimiento == null) {
        return _problema(404, 'No existe el movimiento $id');
      }
      if (peticion.method == 'PUT') {
        final categoria = _categoriaDe(cuerpo, correo);
        if (cuerpo['tipo'] == 'GASTO' && categoria == null) {
          return _problema(404, 'No existe la categoría');
        }
        movimiento.aplicar(cuerpo, categoria);
        return _json(200, movimiento.json);
      }
      if (peticion.method == 'DELETE') {
        _movimientos.remove(movimiento);
        return http.Response('', 204);
      }
    }
    if (ruta.startsWith('/api/limites/')) {
      final limite = _limites
          .where((l) => l.id == id && l.duenio == correo)
          .firstOrNull;
      if (limite == null) return _problema(404, 'No existe el límite $id');
      if (peticion.method == 'PUT') {
        limite.monto = (cuerpo['monto_limite'] as num).toDouble();
        return _json(200, limite.json);
      }
      if (peticion.method == 'DELETE') {
        _limites.remove(limite);
        return http.Response('', 204);
      }
    }
    return _problema(404, 'Not Found');
  }

  _Categoria? _categoriaDe(Map<String, dynamic> cuerpo, String correo) =>
      _categorias
          .where(
            (c) =>
                c.id == cuerpo['categoria_id'] &&
                (c.duenio == null || c.duenio == correo),
          )
          .firstOrNull;

  /// Mismas reglas que el servidor: RN2 (presupuesto = ingresos del mes) y
  /// RF14 (alerta al 80 %, excedido al superar el límite).
  Map<String, Object?> _resumen(String correo, int anio, int mes) {
    final delMes = _movimientos.where(
      (m) => m.duenio == correo && m.fecha.year == anio && m.fecha.month == mes,
    );
    double suma(String tipo) => delMes
        .where((m) => m.tipo == tipo)
        .fold(0.0, (total, m) => total + m.monto);
    final ingresos = suma('INGRESO');
    final gastos = suma('GASTO');
    final gastado = <_Categoria, double>{};
    for (final m in delMes.where((m) => m.tipo == 'GASTO')) {
      gastado.update(m.categoria!, (t) => t + m.monto, ifAbsent: () => m.monto);
    }
    final limites = {
      for (final l in _limites)
        if (l.duenio == correo && l.anio == anio && l.mes == mes)
          l.categoria: l,
    };
    final categorias = {...gastado.keys, ...limites.keys}.map((c) {
      final g = gastado[c] ?? 0;
      final l = limites[c];
      return {
        'categoria_id': c.id,
        'categoria': c.nombre,
        'gastado': g,
        'limite_id': l?.id,
        'limite': l?.monto,
        'disponible': l == null ? null : l.monto - g,
        'porcentaje': l == null ? null : (g * 100 / l.monto).round(),
        'nivel': l == null
            ? null
            : g > l.monto
            ? 'EXCEDIDO'
            : g >= l.monto * 0.8
            ? 'ALERTA'
            : 'NORMAL',
      };
    }).toList();
    return {
      'anio': anio,
      'mes': mes,
      'ingresos': ingresos,
      'gastos': gastos,
      'disponible': ingresos - gastos,
      'porcentaje_usado': ingresos > 0
          ? (gastos * 100 / ingresos).round()
          : null,
      'categorias': categorias,
    };
  }

  bool _duplicada(String nombre, String correo) => _categorias.any(
    (c) =>
        c.estado == 'ACTIVA' &&
        (c.duenio == null || c.duenio == correo) &&
        c.nombre.toLowerCase() == nombre.toLowerCase(),
  );

  void _cerrarSesiones(String correo) {
    _accessTokens.removeWhere((_, valor) => valor == correo);
    _refreshTokens.removeWhere((_, valor) => valor == correo);
  }

  Map<String, Object?> _sesion(String correo) {
    final access = 'access-${++_tokens}';
    final refresh = 'refresh-${_tokens.toString().padLeft(40, '0')}';
    _accessTokens[access] = correo;
    _refreshTokens[refresh] = correo;
    return {
      'access_token': access,
      'refresh_token': refresh,
      'token_type': 'bearer',
      'expires_in': 900,
      'usuario': _usuarios[correo]!.json,
    };
  }

  static http.Response _json(int estado, Object cuerpo) => http.Response(
    jsonEncode(cuerpo),
    estado,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  static http.Response _problema(int estado, String detalle) => http.Response(
    jsonEncode({'type': 'about:blank', 'status': estado, 'detail': detalle}),
    estado,
    headers: {'content-type': 'application/problem+json; charset=utf-8'},
  );
}

class _Usuario {
  _Usuario(this.id, this.nombre, this.correo, this.contrasena);

  final int id;
  String nombre;
  final String correo;
  String contrasena;

  Map<String, Object?> get json => {
    'id': id,
    'nombre': nombre,
    'correo': correo,
    'rol': 'USUARIO',
    'permisos': [
      'cuenta:leer',
      'cuenta:editar',
      'categorias:leer',
      'categorias:escribir',
      'movimientos:leer',
      'movimientos:escribir',
      'presupuesto:leer',
      'presupuesto:escribir',
    ],
  };
}

String _fecha(DateTime f) =>
    '${f.year}-${f.month.toString().padLeft(2, '0')}-${f.day.toString().padLeft(2, '0')}';

class _Movimiento {
  _Movimiento({
    required this.id,
    required this.duenio,
    this.tipo = 'GASTO',
    this.monto = 0,
    DateTime? fecha,
    this.categoria,
    this.fuente,
    this.descripcion,
  }) : fecha = fecha ?? DateTime.now();

  final int id;
  final String duenio;
  String tipo;
  double monto;
  DateTime fecha;
  _Categoria? categoria;
  String? fuente;
  String? descripcion;
  String origen = 'MANUAL';

  void aplicar(Map<String, dynamic> cuerpo, _Categoria? nueva) {
    tipo = cuerpo['tipo'] as String;
    monto = (cuerpo['monto'] as num).toDouble();
    fecha = DateTime.parse(cuerpo['fecha'] as String);
    categoria = tipo == 'GASTO' ? nueva : null;
    fuente = cuerpo['fuente'] as String?;
    descripcion = cuerpo['descripcion'] as String?;
    origen = cuerpo['origen'] as String? ?? 'MANUAL';
  }

  Map<String, Object?> get json => {
    'id': id,
    'tipo': tipo,
    'monto': monto,
    'fecha': _fecha(fecha),
    'categoria_id': categoria?.id,
    'categoria': categoria?.nombre,
    'fuente': fuente,
    'descripcion': descripcion,
    'origen': origen,
  };
}

class _Limite {
  _Limite(
    this.id,
    this.duenio,
    this.categoria,
    this.anio,
    this.mes,
    this.monto,
  );

  final int id;
  final String duenio;
  final _Categoria categoria;
  final int anio;
  final int mes;
  double monto;

  Map<String, Object?> get json => {
    'id': id,
    'categoria_id': categoria.id,
    'categoria': categoria.nombre,
    'anio': anio,
    'mes': mes,
    'monto_limite': monto,
  };
}

class _Categoria {
  _Categoria(this.id, this.nombre, this.duenio);

  final int id;
  String nombre;
  final String? duenio;
  String estado = 'ACTIVA';

  Map<String, Object?> get json => {
    'id': id,
    'nombre': nombre,
    'predefinida': duenio == null,
    'estado': estado,
  };
}
