# App móvil Flutter

Avance demostrable: registro, ingreso, perfil, cambio de contraseña, cierre de sesión y gestión privada de categorías. Usa Flutter 3.50.2 (Dart 3.14.2).

## Estructura (MVC)

```
lib/
├── main.dart                 Arranque: crea los servicios y la app
├── config/app_config.dart    URL del backend (--dart-define) y tiempos
├── models/                   Usuario, Tokens, Categoria (lectura de JSON)
├── services/                 Acceso al backend
│   ├── api_client.dart       HTTP, token Bearer, renovación única, Problem Details
│   ├── session_store.dart    Tokens cifrados con el Keystore de Android
│   ├── auth_api.dart         /api/auth
│   ├── categorias_api.dart   /api/categorias
│   └── servicios.dart        Composición de dependencias
├── controllers/              Estado y reglas de presentación
│   ├── sesion_controller.dart      Visitante, autenticado, sin conexión
│   └── categorias_controller.dart  Lista, filtros, búsqueda y CRUD
├── utils/                    Validaciones y normalización de texto
└── views/                    Pantallas y componentes
    ├── vozgasto_app.dart     Tema y navegación según el estado de sesión
    ├── auth/                 Ingreso y registro
    ├── inicio/               Navegación inferior (Categorías, Mi cuenta)
    ├── categorias/           Lista, tarjeta y formulario
    ├── cuenta/               Perfil, contraseña y cierre de sesión
    ├── comun/                Mensajes, botones, estados vacíos y de carga
    └── tema/                 Colores y tema Material 3
```

Las vistas solo llaman a controladores; los controladores solo llaman a servicios; los servicios son los únicos que conocen HTTP. Cualquier fallo de red o del servidor llega como `ApiException` con un mensaje listo para mostrar.

## Comportamiento de la sesión

- El access token se renueva antes de caducar y, si varias peticiones reciben 401 a la vez, se renueva una sola vez.
- Si el servidor revoca la sesión, la app vuelve al ingreso con el aviso «Tu sesión terminó».
- Cerrar sesión borra los tokens del teléfono aunque no haya conexión.
- Cambiar la contraseña cierra todas las sesiones y pide ingresar de nuevo.
- Si al abrir la app el servidor no responde, se ofrece reintentar o ingresar con otra cuenta.

## Comandos

```powershell
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

Las pruebas (`test/`) usan un backend en memoria que imita el contrato real, así que no necesitan red ni Docker.

La URL inicial se fija al compilar con `--dart-define=API_BASE_URL=...` y nunca lleva secretos. En el APK debug se puede cambiar desde la pantalla de ingreso («Servidor · Cambiar»), útil cuando cambia la IP del computador con Docker; la dirección queda guardada en el teléfono. El APK debug admite HTTP para la demostración local; el release exige HTTPS.
