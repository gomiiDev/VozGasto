import 'package:flutter_test/flutter_test.dart';
import 'package:vozgasto/services/reconocedor_voz.dart';

void main() {
  test('prefiere el español de Ecuador', () {
    expect(elegirIdioma(['en_US', 'es_ES', 'es_MX', 'es_EC']), 'es_EC');
    expect(elegirIdioma(['en-US', 'es-ES', 'es-EC']), 'es-EC');
  });

  test('si no está, elige otro español', () {
    expect(elegirIdioma(['en_US', 'es_ES', 'es_US']), 'es_US');
    expect(elegirIdioma(['en_US', 'es_ES']), 'es_ES');
  });

  test('si el teléfono no informa español, lo pide igual', () {
    expect(elegirIdioma([]), 'es_EC');
    expect(elegirIdioma(['en_US', 'est_EE']), 'es_EC');
  });

  test('distingue no oír nada de una falla del servicio', () {
    expect(fallaDe('error_no_match'), FallaVoz.sinVoz);
    expect(fallaDe('error_speech_timeout'), FallaVoz.sinVoz);
    expect(fallaDe('error_network'), FallaVoz.servicio);
    expect(fallaDe('error_server'), FallaVoz.servicio);
  });
}
