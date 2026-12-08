# App móvil Flutter

Login, registro, perfil, cambio de contraseña y gestión privada de categorías.
Arquitectura MVC: `models`, `views`, `controllers`; `services` conecta con FastAPI y guarda la sesión de forma segura.

Consulta el README de la raíz para ejecutar en emulador o teléfono y generar el APK. Usa Flutter 3.50.2 y ejecuta `flutter pub get`, `flutter analyze` y `flutter test`.

La URL se fija al compilar con `--dart-define=API_BASE_URL=...`; nunca lleva secretos. Debug admite HTTP para la demostración local. Release exige HTTPS.
