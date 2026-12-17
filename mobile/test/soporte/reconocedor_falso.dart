import 'package:vozgasto/services/reconocedor_voz.dart';

/// Reconocedor sin micrófono: la prueba decide qué «oye».
class ReconocedorFalso implements ReconocedorVoz {
  DisponibilidadVoz disponibilidad = DisponibilidadVoz.lista;
  int detenciones = 0;
  int cancelaciones = 0;

  late void Function(String texto, {required bool esFinal}) reconocer;
  late void Function(FallaVoz falla) fallar;
  late void Function() terminar;

  void decir(String frase) => reconocer(frase, esFinal: true);

  @override
  Future<DisponibilidadVoz> preparar() async => disponibilidad;

  @override
  Future<void> escuchar({
    required void Function(String texto, {required bool esFinal}) alReconocer,
    required void Function(FallaVoz falla) alFallar,
    required void Function() alTerminar,
  }) async {
    reconocer = alReconocer;
    fallar = alFallar;
    terminar = alTerminar;
  }

  @override
  Future<void> detener() async => detenciones++;

  @override
  Future<void> cancelar() async => cancelaciones++;
}
