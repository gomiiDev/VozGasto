# Voz Gasto · Login y categorías

Avance demostrable: registro, login, sesiones JWT, cierre de sesión, perfil, cambio de contraseña y CRUD privado de categorías. Flutter MVC y FastAPI en capas. Sin administrador: cada usuario accede únicamente a sus datos. Las 8 categorías predefinidas están protegidas.

## Backend con Docker (recomendado)

Requisito: Docker Desktop iniciado, con contenedores Linux y Docker Compose v2.
Desde la raíz del repositorio, en PowerShell:

```powershell
powershell -ExecutionPolicy Bypass -File infra/init-local.ps1
docker compose up --build -d --wait
docker compose ps
```

En Linux/macOS: `sh infra/init-local.sh` y después el mismo comando de Compose.
Swagger: http://localhost:8000/docs · Salud: http://localhost:8000/api/salud

Compose ejecuta las migraciones antes de iniciar FastAPI. PostgreSQL conserva las cuentas y categorías en un volumen. `docker compose down` detiene los servicios conservando datos. No uses `down -v` si quieres conservarlos. Las claves se generan en `.env`, que no se sube a Git. No cambies DB_PASSWORD después de crear el volumen sin cambiar también la contraseña de PostgreSQL.

## Backend sin Docker: demostración inmediata

Python 3.12. Desde `backend/`:

```powershell
py -3.12 -m venv .venv
.venv\Scripts\python -m pip install -r requirements-dev.txt
.venv\Scripts\python -m uvicorn app.main:app --host 0.0.0.0 --port 8000
```

El perfil dev usa SQLite en memoria: los datos se reinician al detener el servidor. Carga 8 categorías base y 3 ejemplos para cada cuenta registrada. En Docker usa PostgreSQL persistente, sin ejemplos.

### Demostración en Swagger

1. POST `/api/auth/registro`: `{"nombre":"Antonio","correo":"antonio@example.com","contrasena":"MiClaveSegura123"}`.
2. Copia `access_token`. Pulsa **Authorize** y pega el token (sin escribir `Bearer`).
3. GET `/api/categorias`. POST con `{"nombre":"Viajes"}`. PUT para cambiar el nombre. PATCH `/ID/baja` para dar de baja.
4. Intenta cambiar una categoría predefinida: la API lo impide. Registra otra cuenta: no ve las categorías privadas de la primera.
5. POST `/api/auth/logout` revoca la sesión. El token anterior deja de funcionar.

También incluye movimientos, presupuesto, límites y la interpretación de frases dictadas. Todavía no incluye reportes ni notificaciones push.

## App Android y APK

Requisitos: Flutter **3.50.2** (Dart 3.14.2), Android SDK, JDK compatible con Gradle y licencias Android aceptadas. Ejecuta `flutter doctor` y `flutter doctor --android-licenses`. El proyecto Android ya está generado.

En la app: pestaña **Categorías** (resumen, búsqueda sin tildes, filtros Todas/Mías/Predefinidas/Eliminadas, crear, renombrar y dar de baja) y pestaña **Mi cuenta** (nombre, cambio de contraseña y cierre de sesión). El botón **Dictar** registra un gasto o un ingreso por voz: pide permiso para usar el micrófono y muestra una propuesta antes de guardar.

```powershell
cd mobile
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

APK de demostración: `mobile/build/app/outputs/flutter-apk/app-debug.apk`. El debug admite HTTP local y está firmado automáticamente para instalación directa.

**Teléfono por USB (opción más sencilla):** activa depuración USB y ejecuta `adb reverse tcp:8000 tcp:8000`. Compila o ejecuta con `--dart-define=API_BASE_URL=http://127.0.0.1:8000`. Mantén el cable conectado y el backend activo.

**Teléfono por Wi-Fi:** conecta computadora y teléfono a la misma red; en `.env` cambia `API_BIND=0.0.0.0` y ejecuta `docker compose up -d`. Usa la IPv4 de la computadora, por ejemplo `flutter build apk --debug --dart-define=API_BASE_URL=http://192.168.1.20:8000`. Permite el puerto 8000 en la red privada del firewall. La dirección es un ejemplo: usa la tuya. `localhost` dentro del teléfono no es tu computadora.

**APK release:** `flutter build apk --release --dart-define=API_BASE_URL=https://tu-api.example.com`. Release bloquea HTTP y requiere HTTPS. La firma incluida es de desarrollo; antes de publicar en tiendas configura tu propia firma. Este avance no publica la app ni expone una API pública en Internet.

## Acceso y seguridad

Visitante: registro/login. Usuario registrado: su perfil y sus propias categorías. El servidor asigna el rol USUARIO y aplica permisos por operación y propietario; el cliente no puede asignarse roles ni acceder a otras cuentas. Contraseñas con Argon2, access token de 15 minutos, refresh token rotativo de 7 días guardado como hash en el servidor y almacenamiento seguro en Android. Logout revoca la sesión; cambiar contraseña revoca todas las sesiones. Cinco fallos bloquean temporalmente el login durante cinco minutos con el mismo mensaje genérico.

## Verificación y estructura

```powershell
cd backend
.venv\Scripts\python -m ruff check .
.venv\Scripts\python -m ruff format --check .
.venv\Scripts\python -m pytest -p no:cacheprovider
```

`backend/app`: API → servicios → repositorios/modelos. `mobile/lib`: models, services, controllers y views (detalle en `mobile/README.md`). `compose.yaml`: API y PostgreSQL. `docs/07-avance-autenticacion/CONTRATO.md`: alcance y contrato. `postman/specs/vozgasto.openapi.json`: contrato OpenAPI exportado (se regenera con `python -m scripts.exportar_openapi` desde `backend/`; una prueba falla si queda desactualizado). `backend/migrations`: esquema persistente.

Las pruebas PostgreSQL son destructivas y requieren `TEST_DATABASE_URL` de una base exclusiva. Las migraciones iniciales están previstas para una base nueva; no ejecutes sobre una base antigua sin versionar sin respaldarla y preparar su adopción.

Equipo: Antonio Revilla, Carlos Granda y Carlos Hernández · ESPE · NRC 36848 · Grupo 4.
