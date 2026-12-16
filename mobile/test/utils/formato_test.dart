import 'package:flutter_test/flutter_test.dart';
import 'package:vozgasto/utils/formato.dart';
import 'package:vozgasto/utils/validadores.dart';

void main() {
  group('formatearDinero', () {
    test('usa punto de miles y coma decimal', () {
      expect(formatearDinero(1234.5), r'$1.234,50');
      expect(formatearDinero(0), r'$0,00');
      expect(formatearDinero(1000000), r'$1.000.000,00');
    });

    test('pone el signo cuando corresponde', () {
      expect(formatearDinero(-4.5), r'-$4,50');
      expect(formatearDinero(450, conSigno: true), r'+$450,00');
      expect(formatearDinero(-4.5, conSigno: true), r'-$4,50');
    });
  });

  group('fechas', () {
    final hoy = DateTime(2026, 12, 15, 18, 30);

    test('fechaRelativa dice Hoy, Ayer o la fecha', () {
      expect(fechaRelativa(DateTime(2026, 12, 15, 8), hoy: hoy), 'Hoy');
      expect(fechaRelativa(DateTime(2026, 12, 14, 23), hoy: hoy), 'Ayer');
      expect(fechaRelativa(DateTime(2026, 12, 1), hoy: hoy), '1 de diciembre');
    });

    test('mesYAnio empieza con mayúscula', () {
      expect(mesYAnio(hoy), 'Diciembre 2026');
    });

    test('diasRestantesDelMes cuenta el día de hoy', () {
      expect(diasRestantesDelMes(hoy), 17);
      expect(diasRestantesDelMes(DateTime(2026, 2, 28)), 1);
    });
  });

  group('Validadores.monto', () {
    test('acepta coma o punto con hasta dos decimales', () {
      expect(Validadores.monto('4,50'), isNull);
      expect(Validadores.monto('4.5'), isNull);
      expect(Validadores.monto('120'), isNull);
    });

    test('rechaza vacío, cero y formatos inválidos', () {
      expect(Validadores.monto(''), 'Escribe el monto.');
      expect(Validadores.monto('0'), 'El monto debe ser mayor que cero.');
      expect(
        Validadores.monto('1,234'),
        'Usa un número con hasta 2 decimales.',
      );
      expect(Validadores.monto('abc'), 'Usa un número con hasta 2 decimales.');
    });

    test('RN1: no pasa de 10 000', () {
      expect(Validadores.monto('10000'), isNull);
      expect(Validadores.monto('10000,01'), r'El monto máximo es $10.000.');
    });
  });

  test('CU13 4a: el límite debe ser mayor que 0', () {
    expect(Validadores.limite('0'), 'El límite debe ser mayor que 0');
    expect(Validadores.limite('200'), isNull);
  });

  test('RF3: el ingreso necesita una fuente', () {
    expect(Validadores.fuente(' '), 'Escribe de dónde viene el ingreso.');
    expect(Validadores.fuente('Sueldo'), isNull);
  });
}
