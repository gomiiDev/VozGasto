import 'dart:async';

import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';

enum DisponibilidadVoz { lista, sinPermiso, noDisponible }

enum FallaVoz {
  /// Nadie habló o no se entendió ninguna palabra: basta con repetir.
  sinVoz,

  /// El servicio de reconocimiento falló o no tiene conexión (RNF7).
  servicio,
}

/// Convierte la voz en texto (CU11). Es una interfaz para poder probar la
/// app sin micrófono.
abstract interface class ReconocedorVoz {
  /// Pide el permiso del micrófono si hace falta y prepara el servicio.
  Future<DisponibilidadVoz> preparar();

  /// Escucha una frase. [alReconocer] recibe el texto a medida que se
  /// reconoce; [alTerminar] avisa que dejó de escuchar.
  Future<void> escuchar({
    required void Function(String texto, {required bool esFinal}) alReconocer,
    required void Function(FallaVoz falla) alFallar,
    required void Function() alTerminar,
  });

  /// Deja de escuchar y entrega lo reconocido.
  Future<void> detener();

  /// Deja de escuchar y descarta lo reconocido.
  Future<void> cancelar();
}

/// Reconocedor del sistema operativo. El audio no pasa por nuestro servidor.
class ReconocedorDelTelefono implements ReconocedorVoz {
  ReconocedorDelTelefono([SpeechToText? voz]) : _voz = voz ?? SpeechToText();

  static const duracionMaxima = Duration(seconds: 20);
  static const _silencio = Duration(seconds: 4);

  final SpeechToText _voz;
  String? _idioma;

  @override
  Future<DisponibilidadVoz> preparar() async {
    try {
      final lista = await _voz.initialize(
        // Sin esta opción también pediría el permiso de Bluetooth.
        options: [SpeechToText.androidNoBluetooth],
      );
      if (!lista) {
        return await _voz.hasPermission
            ? DisponibilidadVoz.noDisponible
            : DisponibilidadVoz.sinPermiso;
      }
      _idioma ??= elegirIdioma([
        for (final idioma in await _voz.locales()) idioma.localeId,
      ]);
      return DisponibilidadVoz.lista;
    } on PlatformException {
      return DisponibilidadVoz.noDisponible;
    }
  }

  @override
  Future<void> escuchar({
    required void Function(String texto, {required bool esFinal}) alReconocer,
    required void Function(FallaVoz falla) alFallar,
    required void Function() alTerminar,
  }) async {
    _voz
      ..errorListener = ((error) => alFallar(fallaDe(error.errorMsg)))
      ..statusListener = (estado) {
        if (estado == SpeechToText.doneStatus) alTerminar();
      };
    try {
      await _voz.listen(
        onResult: (resultado) => alReconocer(
          resultado.recognizedWords,
          esFinal: resultado.finalResult,
        ),
        listenOptions: SpeechListenOptions(
          localeId: _idioma,
          listenFor: duracionMaxima,
          pauseFor: _silencio,
          cancelOnError: true,
        ),
      );
    } on ListenFailedException {
      alFallar(FallaVoz.servicio);
    }
  }

  @override
  Future<void> detener() => _voz.stop();

  @override
  Future<void> cancelar() => _voz.cancel();
}

/// Español de Ecuador si el teléfono lo ofrece; si no, el más parecido.
String elegirIdioma(List<String> disponibles) {
  const preferidos = ['es_ec', 'es_419', 'es_us', 'es_mx', 'es_co', 'es_pe'];
  final porClave = {
    for (final id in disponibles) id.toLowerCase().replaceAll('-', '_'): id,
  };
  for (final preferido in preferidos) {
    final id = porClave[preferido];
    if (id != null) return id;
  }
  // Algunos teléfonos no informan sus idiomas: se pide español igualmente.
  return porClave.entries
          .where((e) => e.key == 'es' || e.key.startsWith('es_'))
          .firstOrNull
          ?.value ??
      'es_EC';
}

FallaVoz fallaDe(String codigo) => switch (codigo) {
  'error_no_match' || 'error_speech_timeout' => FallaVoz.sinVoz,
  _ => FallaVoz.servicio,
};
