import 'package:flutter_test/flutter_test.dart';
import 'package:vozgasto/controllers/voz_controller.dart';
import 'package:vozgasto/models/movimiento.dart';
import 'package:vozgasto/services/api_client.dart';
import 'package:vozgasto/services/reconocedor_voz.dart';
import 'package:vozgasto/services/servicios.dart';

import '../soporte/almacen_en_memoria.dart';
import '../soporte/backend_falso.dart';
import '../soporte/reconocedor_falso.dart';

void main() {
  const correo = 'ana@example.com';
  const frase = 'gasté 12 dólares en comida';
  const espera = Duration(milliseconds: 40);
  late BackendFalso backend;
  late ReconocedorFalso reconocedor;
  late VozController voz;

  setUp(() async {
    backend = BackendFalso()
      ..crearCuenta(correo, 'ClaveSegura1')
      ..entender(
        frase,
        monto: 12,
        categoria: 'Alimentación',
        descripcion: 'Comida',
      );
    reconocedor = ReconocedorFalso();
    final servicios = Servicios.desde(
      ApiClient(
        almacen: AlmacenEnMemoria(),
        cliente: backend.cliente,
        baseUrl: 'http://api.local',
      ),
      reconocedor: reconocedor,
    );
    await servicios.auth.ingresar(correo: correo, contrasena: 'ClaveSegura1');
    voz = VozController(
      servicios.reconocedor,
      servicios.voz,
      alGuardar: servicios.movimientos.crear,
      espera: espera,
    );
  });

  Future<void> asentar() => Future<void>.delayed(espera ~/ 4);

  Future<void> dictar(String texto) async {
    await voz.dictar();
    reconocedor.decir(texto);
    await asentar();
  }

  test('propone lo que entendió sin guardar nada (RN3)', () async {
    await dictar(frase);

    expect(voz.estado, EstadoVoz.propuesta);
    expect(voz.propuesta!.borrador.monto, 12);
    expect(voz.propuesta!.puedeConfirmar, isTrue);
    expect(backend.totalMovimientos, 0);
  });

  test('confirmar guarda el movimiento con origen voz (HU10 C1)', () async {
    await dictar(frase);
    final guardado = await voz.confirmar();

    expect(guardado!.porVoz, isTrue);
    expect(guardado.categoria, 'Alimentación');
    expect(backend.totalMovimientos, 1);
  });

  test('corregir cambia la propuesta y no guarda (CU10 5a)', () async {
    await dictar(frase);
    voz.corregir(
      MovimientoDatos(
        tipo: TipoMovimiento.gasto,
        monto: 12,
        fecha: DateTime.now(),
        categoriaId: backend.idCategoria('Salud'),
      ),
    );
    expect(backend.totalMovimientos, 0);

    final guardado = await voz.confirmar();
    expect(guardado!.categoria, 'Salud');
    expect(guardado.porVoz, isTrue);
  });

  test('muestra el texto mientras la persona habla', () async {
    await voz.dictar();
    reconocedor.reconocer('gasté 12', esFinal: false);

    expect(voz.texto, 'gasté 12');
    expect(voz.estado, EstadoVoz.escuchando);
  });

  test('sin monto permite repetir o escribir (CU10 4a)', () async {
    backend.entender(
      'compré comida',
      categoria: 'Alimentación',
      avisos: {'SIN_MONTO': 'No entendí el monto'},
    );
    await dictar('compré comida');

    expect(voz.estado, EstadoVoz.listo);
    expect(voz.mensaje, 'No entendí el monto.');
    expect(voz.borrador!.categoriaId, backend.idCategoria('Alimentación'));

    await dictar(frase);
    expect(voz.estado, EstadoVoz.propuesta);
  });

  test('con un dato por revisar no se puede confirmar (CU10 4d)', () async {
    backend.entender(
      'gasté veinte mil',
      monto: 20000,
      categoria: 'Otros',
      avisos: {'MONTO_INVALIDO': 'El monto no es válido'},
    );
    await dictar('gasté veinte mil');

    expect(voz.propuesta!.puedeConfirmar, isFalse);
    expect(await voz.confirmar(), isNull);
    expect(backend.totalMovimientos, 0);
  });

  test('sin permiso lo explica (CU10 2a)', () async {
    reconocedor.disponibilidad = DisponibilidadVoz.sinPermiso;
    await voz.dictar();

    expect(voz.estado, EstadoVoz.listo);
    expect(voz.mensaje, VozController.mensajeSinPermiso);
  });

  test('sin reconocedor en el teléfono lo explica', () async {
    reconocedor.disponibilidad = DisponibilidadVoz.noDisponible;
    await voz.dictar();
    expect(voz.mensaje, VozController.mensajeNoDisponible);
  });

  test('si no se oye nada, se puede repetir', () async {
    await voz.dictar();
    reconocedor.fallar(FallaVoz.sinVoz);
    expect(voz.mensaje, VozController.mensajeSinVoz);

    await voz.dictar();
    reconocedor.terminar();
    expect(voz.estado, EstadoVoz.listo);
    expect(voz.mensaje, VozController.mensajeSinVoz);
  });

  group('plan B conserva el texto reconocido (RNF7)', () {
    void compruebaPlanB() {
      expect(voz.estado, EstadoVoz.escribir);
      expect(voz.borrador!.descripcion, frase);
      expect(voz.borrador!.fuente, frase);
      expect(voz.borrador!.origen, OrigenMovimiento.manual);
      expect(voz.borrador!.aviso, isNotNull);
      expect(backend.totalMovimientos, 0);
    }

    test('si falla el servicio de voz', () async {
      await voz.dictar();
      reconocedor.reconocer(frase, esFinal: false);
      reconocedor.fallar(FallaVoz.servicio);
      compruebaPlanB();
    });

    test('si no llega el texto final a tiempo', () async {
      await voz.dictar();
      reconocedor.reconocer(frase, esFinal: false);
      reconocedor.terminar();
      expect(voz.estado, EstadoVoz.escuchando);
      await Future<void>.delayed(espera * 2);
      compruebaPlanB();
      expect(reconocedor.cancelaciones, 1);
    });

    test('si la persona termina y la voz no responde', () async {
      await voz.dictar();
      reconocedor.reconocer(frase, esFinal: false);
      await voz.terminar();
      expect(reconocedor.detenciones, 1);
      await Future<void>.delayed(espera * 2);
      compruebaPlanB();
    });

    test('si el servidor tarda demasiado', () async {
      backend.demoraVoz = espera * 3;
      await dictar(frase);
      expect(voz.estado, EstadoVoz.interpretando);
      await Future<void>.delayed(espera * 2);
      compruebaPlanB();
    });

    test('si no hay conexión', () async {
      await voz.dictar();
      backend.sinRed = true;
      reconocedor.decir(frase);
      await asentar();
      compruebaPlanB();
    });

    test('si el servidor falla', () async {
      await voz.dictar();
      backend.errorInterno = true;
      reconocedor.decir(frase);
      await asentar();
      compruebaPlanB();
    });
  });

  test('un rechazo del servidor se muestra y permite repetir', () async {
    await dictar('frase que el servidor rechaza');
    expect(voz.estado, EstadoVoz.listo);
    expect(voz.mensaje, 'Los datos enviados no son válidos');
  });

  test('si no se pudo guardar, la propuesta sigue en pantalla', () async {
    await dictar(frase);
    backend.sinRed = true;
    expect(await voz.confirmar(), isNull);
    expect(voz.estado, EstadoVoz.propuesta);
    expect(voz.mensaje, isNotNull);

    backend.sinRed = false;
    expect(await voz.confirmar(), isNotNull);
    expect(backend.totalMovimientos, 1);
  });

  test('cerrar la pantalla deja de escuchar e ignora lo que llegue', () async {
    await voz.dictar();
    voz.dispose();
    expect(reconocedor.cancelaciones, 1);
    reconocedor.decir(frase);
    await asentar();
    expect(backend.peticiones, isNot(contains('POST /api/voz/interpretar')));
  });
}
