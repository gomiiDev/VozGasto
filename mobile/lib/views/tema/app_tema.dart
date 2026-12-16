import 'package:material_ui/material_ui.dart';

/// Paleta de Voz Gasto.
abstract final class AppColores {
  static const tinta = Color(0xFF152D3B);
  static const tintaSuave = Color(0xFF3E5664);
  static const acento = Color(0xFF087F6A);
  static const menta = Color(0xFF7EE0B9);
  static const mentaClara = Color(0xFFE3F4ED);
  static const fondo = Color(0xFFF4F7FA);
  static const superficie = Colors.white;
  static const textoSobreTinta = Color(0xFFBDD5D8);
  static const neutroClaro = Color(0xFFEDF0F4);
  static const error = Color(0xFFB3261E);
  static const errorFondo = Color(0xFFFFEDEB);
  static const errorTexto = Color(0xFF9D2828);
  static const infoFondo = Color(0xFFE6F0FA);
  static const infoTexto = Color(0xFF1D4E7A);
  static const advertencia = Color(0xFFC77700);
  static const advertenciaFondo = Color(0xFFFFF3DC);
  static const advertenciaTexto = Color(0xFF7A4A00);
}

abstract final class AppTema {
  static const radio = 16.0;

  static ThemeData claro() {
    final esquema = ColorScheme.fromSeed(
      seedColor: AppColores.acento,
      primary: AppColores.acento,
      surface: AppColores.fondo,
      error: AppColores.error,
    );
    final bordeRedondeado = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radio),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: esquema,
      scaffoldBackgroundColor: AppColores.fondo,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColores.fondo,
        foregroundColor: AppColores.tinta,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColores.tinta,
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColores.superficie,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: bordeRedondeado,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColores.superficie,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFD5DDE3)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColores.acento,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColores.acento,
        foregroundColor: Colors.white,
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: AppColores.superficie,
        indicatorColor: AppColores.mentaClara,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
    );
  }
}
