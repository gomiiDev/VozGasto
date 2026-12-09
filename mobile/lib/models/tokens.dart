/// Pareja de tokens de una sesión. Solo se guarda en almacenamiento seguro.
class Tokens {
  final String access;
  final String refresh;

  /// Momento local en que caduca el access token.
  final DateTime expiraEn;

  const Tokens({
    required this.access,
    required this.refresh,
    required this.expiraEn,
  });

  /// Lee la respuesta de sesión del backend (`expires_in` en segundos).
  factory Tokens.desdeRespuesta(Map<String, dynamic> json, DateTime ahora) =>
      Tokens(
        access: json['access_token'] as String,
        refresh: json['refresh_token'] as String,
        expiraEn: ahora.add(Duration(seconds: json['expires_in'] as int)),
      );

  factory Tokens.fromJson(Map<String, dynamic> json) => Tokens(
    access: json['access_token'] as String,
    refresh: json['refresh_token'] as String,
    expiraEn: DateTime.parse(json['expira_en'] as String),
  );

  Map<String, dynamic> toJson() => {
    'access_token': access,
    'refresh_token': refresh,
    'expira_en': expiraEn.toUtc().toIso8601String(),
  };

  bool caducaAntesDe(DateTime momento) => !expiraEn.isAfter(momento);
}
