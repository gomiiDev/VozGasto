/// Configuración fija en tiempo de compilación.
///
/// La URL del backend se indica al compilar:
/// `flutter build apk --dart-define=API_BASE_URL=http://10.0.2.2:8000`.
abstract final class AppConfig {
  /// 10.0.2.2 es el equipo anfitrión visto desde el emulador de Android.
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  static const tiempoEspera = Duration(seconds: 20);

  /// RNF7: pasado este tiempo sin respuesta de la voz, se escribe a mano.
  static const esperaVoz = Duration(seconds: 5);

  /// Se renueva el access token un poco antes de que caduque.
  static const margenRenovacion = Duration(seconds: 30);
}
