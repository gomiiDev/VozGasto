const _meses = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

/// Monto en dólares con el formato de Ecuador: `$1.234,50`.
///
/// Con [conSigno] los valores positivos llevan `+`; los negativos siempre
/// llevan `-`.
String formatearDinero(double valor, {bool conSigno = false}) {
  final partes = valor.abs().toStringAsFixed(2).split('.');
  final entero = partes[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  final signo = valor < 0 ? '-' : (conSigno && valor > 0 ? '+' : '');
  return '$signo\$$entero,${partes[1]}';
}

String nombreMes(int mes) => _meses[mes - 1];

/// «Diciembre 2026».
String mesYAnio(DateTime fecha) {
  final mes = nombreMes(fecha.month);
  return '${mes[0].toUpperCase()}${mes.substring(1)} ${fecha.year}';
}

/// «15 de diciembre».
String fechaLarga(DateTime fecha) =>
    '${fecha.day} de ${nombreMes(fecha.month)}';

/// «Hoy», «Ayer» o «15 de diciembre».
String fechaRelativa(DateTime fecha, {DateTime? hoy}) {
  final referencia = hoy ?? DateTime.now();
  final dia = DateTime(fecha.year, fecha.month, fecha.day);
  final hoySinHora = DateTime(
    referencia.year,
    referencia.month,
    referencia.day,
  );
  final dias = hoySinHora.difference(dia).inDays;
  if (dias == 0) return 'Hoy';
  if (dias == 1) return 'Ayer';
  return fechaLarga(fecha);
}

/// Días que faltan para terminar el mes, contando el de hoy.
int diasRestantesDelMes([DateTime? hoy]) {
  final referencia = hoy ?? DateTime.now();
  final ultimoDia = DateTime(referencia.year, referencia.month + 1, 0).day;
  return ultimoDia - referencia.day + 1;
}
