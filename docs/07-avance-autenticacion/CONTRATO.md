# Autenticación y categorías: alcance y contrato

Voz Gasto es una aplicación de finanzas personales. No hay un administrador con
acceso a los datos de otras personas. El visitante solo puede registrarse e iniciar
sesión. La cuenta registrada tiene el rol `USUARIO` y los permisos `cuenta:leer`,
`cuenta:editar`, `categorias:leer` y `categorias:escribir`. Son permisos definidos
por el servidor: el cliente no puede asignarse roles, propietarios ni permisos.

La arquitectura se conserva: Flutter MVC → API FastAPI → servicios → repositorios
→ base de datos. Las categorías predefinidas permanecen protegidas (RN4).

## Contrato previsto antes de implementar

| Método y ruta | Entrada | Resultado |
|---|---|---|
| POST /api/auth/registro | nombre, correo, contrasena (8–128 caracteres) | 201, sesión y cuenta; 409 correo existente; 400 datos inválidos |
| POST /api/auth/login | correo, contrasena | 200 sesión; 401 «Correo o contraseña incorrectos», también para cuenta bloqueada |
| POST /api/auth/refresh | refresh_token | 200 nueva pareja de tokens; 401 si expiró, se revocó o ya se usó |
| POST /api/auth/logout | Bearer access_token | 204, revoca la sesión completa, incluidos sus tokens |
| GET /api/auth/me | Bearer | 200 cuenta, rol y permisos actuales; 401 sin sesión válida |
| PATCH /api/auth/me | Bearer, nombre | 200 cuenta actualizada |
| PUT /api/auth/contrasena | Bearer, contrasena_actual, contrasena_nueva | 204, revoca todas las sesiones; 401 contraseña actual incorrecta |
| GET /api/auth/permisos | Bearer | 200 rol y permisos de la cuenta autenticada |
| GET/POST/PUT/PATCH /api/categorias… | Bearer y contrato anterior de Categorías | Misma funcionalidad; ahora exige sesión y usa el propietario del token |

La respuesta de sesión tiene `access_token`, `refresh_token`, `token_type=bearer`,
`expires_in` y `usuario`. Las contraseñas usan Argon2; el access token es JWT de
corta duración y el refresh token es opaco, rotativo y almacenado como hash.
Logout, cambio de contraseña y caducidad invalidan la sesión en el servidor.
Los errores conservan Problem Details y nunca devuelven contraseñas ni hashes.

La consulta o modificación de una categoría de otra persona responde 404. Incluso
con un token válido, `usuario_id`, `rol`, `permisos`, `estado` y `predefinida` no
son campos admitidos en los formularios de registro/categorías.

## Entrega y límites

Incluye registro, login, renovación y cierre de sesión, perfil, cambio de
contraseña, permisos, CRUD visual de categorías, PostgreSQL persistente con
migraciones, Docker Compose, pruebas y generación de APK de demostración.

Quedan fuera movimientos, saldos, presupuestos, voz, reportes, alertas, recuperación
de contraseña por correo, verificación de correo y publicación en tiendas.
La pantalla inicial autenticada muestra categorías; no simula saldos de HU2.
La autorización por propietario reemplaza al usuario demo del Avance 1.

OpenAPI se exporta desde `crear_app().openapi()` y se guarda en
`postman/specs/vozgasto.openapi.json`. Es la descripción ejecutable de las rutas;
este documento explica las decisiones y los límites de esta entrega.
