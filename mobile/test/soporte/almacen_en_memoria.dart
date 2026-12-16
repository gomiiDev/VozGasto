import 'package:vozgasto/models/tokens.dart';
import 'package:vozgasto/services/session_store.dart';

class AlmacenEnMemoria implements SessionStore {
  AlmacenEnMemoria([this.tokens]);

  Tokens? tokens;

  @override
  Future<Tokens?> leer() async => tokens;

  @override
  Future<void> guardar(Tokens tokens) async => this.tokens = tokens;

  @override
  Future<void> borrar() async => tokens = null;
}
