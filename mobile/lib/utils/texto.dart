const _equivalencias = {
  'á': 'a',
  'é': 'e',
  'í': 'i',
  'ó': 'o',
  'ú': 'u',
  'ü': 'u',
  'ñ': 'n',
};

/// Forma comparable de un texto: minúsculas, sin tildes y sin espacios extra.
///
/// Sigue la misma regla que `Categoria.clave` del backend, para que la búsqueda
/// local considere iguales «Educación» y «educacion».
String normalizarTexto(String texto) {
  final buffer = StringBuffer();
  for (final caracter in texto.toLowerCase().split('')) {
    buffer.write(_equivalencias[caracter] ?? caracter);
  }
  return compactarEspacios(buffer.toString());
}

/// Quita espacios al inicio y al final y deja uno solo entre palabras.
String compactarEspacios(String texto) =>
    texto.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).join(' ');
