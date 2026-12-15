import 'texto.dart';

/// Validaciones de formulario. Reflejan las reglas del backend para avisar
/// antes de enviar, pero el servidor sigue siendo quien decide.
abstract final class Validadores {
  static const longitudMinimaContrasena = 8;
  static const longitudMaximaContrasena = 128;
  static const longitudMaximaNombre = 80;
  static const longitudMaximaCategoria = 40;
  static const longitudMaximaCorreo = 254;

  static final _correo = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final _categoria = RegExp(
    r'^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+(?: [A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+)*$',
  );

  static String? correo(String? valor) {
    final texto = valor?.trim() ?? '';
    if (texto.isEmpty) return 'Escribe tu correo electrónico.';
    if (texto.length > longitudMaximaCorreo || !_correo.hasMatch(texto)) {
      return 'Escribe un correo válido.';
    }
    return null;
  }

  static String? contrasenaRequerida(String? valor) =>
      (valor ?? '').isEmpty ? 'Escribe tu contraseña.' : null;

  static String? contrasenaNueva(String? valor) {
    final longitud = (valor ?? '').length;
    if (longitud < longitudMinimaContrasena) {
      return 'Usa al menos $longitudMinimaContrasena caracteres.';
    }
    if (longitud > longitudMaximaContrasena) {
      return 'Usa como máximo $longitudMaximaContrasena caracteres.';
    }
    return null;
  }

  static String? Function(String?) confirmacion(String Function() original) =>
      (valor) => valor != original() ? 'Las contraseñas no coinciden.' : null;

  static String? nombrePersona(String? valor) {
    final texto = compactarEspacios(valor ?? '');
    if (texto.length < 2) return 'Escribe al menos 2 caracteres.';
    if (texto.length > longitudMaximaNombre) {
      return 'Usa como máximo $longitudMaximaNombre caracteres.';
    }
    return null;
  }

  static String? urlServidor(String? valor) {
    final uri = Uri.tryParse(valor?.trim() ?? '');
    final valida =
        uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
    return valida ? null : 'Usa el formato http://192.168.1.20:8000';
  }

  static const montoMaximo = 10000;
  static final _monto = RegExp(r'^\d{1,7}([.,]\d{1,2})?$');

  /// RN1: monto en dólares, mayor que 0, hasta 10 000 y con dos decimales
  /// como máximo. Acepta coma o punto decimal.
  static String? monto(String? valor) {
    final texto = (valor ?? '').trim();
    if (texto.isEmpty) return 'Escribe el monto.';
    if (!_monto.hasMatch(texto)) return 'Usa un número con hasta 2 decimales.';
    final numero = double.parse(texto.replaceAll(',', '.'));
    if (numero <= 0) return 'El monto debe ser mayor que cero.';
    if (numero > montoMaximo) return 'El monto máximo es \$10.000.';
    return null;
  }

  /// CU13 4a: el límite de una categoría debe ser mayor que 0.
  static String? limite(String? valor) {
    final texto = (valor ?? '').trim();
    if (texto.isEmpty) return 'Escribe el límite.';
    if (!_monto.hasMatch(texto)) return 'Usa un número con hasta 2 decimales.';
    if (double.parse(texto.replaceAll(',', '.')) <= 0) {
      return 'El límite debe ser mayor que 0';
    }
    return null;
  }

  /// RF3: un ingreso debe indicar de dónde viene.
  static String? fuente(String? valor) =>
      compactarEspacios(valor ?? '').length < 2
      ? 'Escribe de dónde viene el ingreso.'
      : null;

  static String? nombreCategoria(String? valor) {
    final texto = compactarEspacios(valor ?? '');
    if (texto.length < 2) return 'Escribe al menos 2 caracteres.';
    if (texto.length > longitudMaximaCategoria) {
      return 'Usa como máximo $longitudMaximaCategoria caracteres.';
    }
    if (!_categoria.hasMatch(texto)) return 'Usa solo letras y espacios.';
    return null;
  }
}
