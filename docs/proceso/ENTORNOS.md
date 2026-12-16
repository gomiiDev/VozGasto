# Entornos de Voz Gasto

Un **entorno** es el conjunto de máquina, configuración, datos y herramientas donde se ejecuta el software. El código del backend será el mismo en los cuatro entornos; solo cambiará la configuración, que se elige con un **perfil**.

Arquitectura de referencia: [diagrama de despliegue](../05-arquitectura/diagramas/Diagrama_Despliegue_VozGasto.png) (app Flutter ↔ API FastAPI ↔ PostgreSQL 16, con la API y la base en contenedores de Docker Compose).

> **Estado a la fecha de este documento (Parte 1 del Avance 1):** el backend todavía no está implementado. Este documento define cómo serán los entornos. Los perfiles y la ejecución local llegan con la Parte 2 (`feature/esqueleto`), y el módulo Categorías con la Parte 3 (`feature/categorias`). La columna «Estado» indica qué existe y cuándo se crea lo que falta.

## Resumen

| Entorno | Perfil (`APP_ENV`) | Base de datos | Cómo se ejecutará | Responsable | Estado |
|---|---|---|---|---|---|
| Local | `dev` | SQLite en memoria, con las 8 categorías predefinidas y 3 de ejemplo | `uvicorn app.main:app --reload` (en `backend/`) | Cada integrante | Planificado: se crea con la Parte 2; los datos de ejemplo llegan con la Parte 3 |
| Pruebas | `test` | SQLite en memoria, vacía en cada prueba | `pytest` (en `backend/`) | Carlos Granda | Existe: en local con `pytest` y, en cada PR a `main`, con GitHub Actions (T2, #19), que además las repite en PostgreSQL 16 |
| Preproducción | `prod` | PostgreSQL 16 en Docker Compose (contenedores `api` y `db`, volumen persistente) | `docker compose up` (archivo en `infra/`) | Antonio Revilla | Aún no existe: se crea con la tarea T3 (#20, docker-compose con FastAPI y PostgreSQL 16) del sprint 2 |
| Producción | `prod` | PostgreSQL 16 en el servidor, con volumen persistente y respaldo | Pipeline de despliegue (Unidad 2) | Calidad y DevOps del sprint | Aún no existe: se crea antes de v1.0.0 (semana 11) |

Preproducción será un ensayo idéntico a producción: la misma imagen de Docker, el mismo perfil `prod` y el mismo motor (PostgreSQL 16). La única diferencia es que mantendrá `/docs` habilitado para ensayar con Swagger UI.

## Perfiles y archivos de configuración (planificado para la Parte 2)

Los archivos estarán en `backend/env/` y se cargarán en este orden. Cada uno sobrescribe lo que coincide con el anterior:

1. `env/base.env`: lo común a todos (nombre de la app, usuario demo).
2. `env/<perfil>.env`: lo propio del perfil (`dev.env`, `test.env` o `prod.env`).
3. `backend/.env` (opcional, ignorado por Git): ajustes personales de cada integrante.
4. Las **variables de entorno reales**, que siempre ganan. Por aquí llegan las credenciales.

| Configuración | dev | test | prod |
|---|---|---|---|
| `DATABASE_URL` | SQLite en memoria | SQLite en memoria | **Obligatoria por variable de entorno**; si falta, la API no debe arrancar |
| `/docs` y `/openapi.json` | Habilitados | Habilitados | Deshabilitados (en preproducción se habilitarán con `DOCS_HABILITADA=true`) |
| Datos de ejemplo | Sí (3 categorías) | No | No |
| Nivel de log | `DEBUG` | `WARNING` | `INFO` |

## Requisitos de la máquina local

Los tres usaremos las mismas versiones, igual que el taller pide el mismo JDK para todos:

| Herramienta | Versión | Para qué |
|---|---|---|
| Python | **3.12.x** (lo fijará `backend/.python-version`) | Ejecutar y probar el backend |
| Git | La última, con `user.name` y `user.email` configurados | Ramas, commits y PR desde el IDE |
| IDE | Visual Studio Code con la extensión Python (de Microsoft) | Editar, ejecutar y usar Git |
| Docker Desktop | 4.x con Docker Compose v2 | Solo para preproducción, cuando exista (T3 #20) |
| Codificación | UTF-8 en el IDE y en Git | Tildes y ñ en código, datos y documentos |

La app móvil (Flutter) tiene sus propios requisitos en [mobile/README.md](../../mobile/README.md).

## Variables de entorno (solo nombres, nunca valores)

| Variable | Entornos | Para qué | Desde |
|---|---|---|---|
| `APP_ENV` | Todos | Perfil activo: `dev` (por defecto), `test` o `prod` | Parte 2 |
| `DATABASE_URL` | Preproducción y producción | URL de PostgreSQL: `postgresql+psycopg://<usuario>:<clave>@<host>:5432/<base>` | Parte 2 |
| `DOCS_HABILITADA` | Preproducción | Habilita `/docs` para ensayar con Swagger UI | Parte 2 |
| `NIVEL_LOG` | Opcional | Cambia el nivel de log del perfil | Parte 2 |
| `USUARIO_DEMO_ID` | Todos (temporal) | Usuario en cuyo nombre trabaja la API hasta que exista JWT (HU2) | Parte 2 |
| `DB_NAME` / `DB_USER` / `DB_PASSWORD` | Preproducción y producción | Base y credenciales del contenedor `db` | T3 (#20) |
| `JWT_SECRETO` | Preproducción y producción | Firma de los tokens de sesión | HU2 (sprint 2) |
| `FCM_CREDENCIALES` | Preproducción y producción | Ruta a las credenciales de Firebase para las alertas | Sprint 5 |

Reglas:

- Las contraseñas y claves **nunca** se escriben en el repositorio. Los archivos `.env` estarán en `.gitignore`; solo se suben los `.env.example`, con valores de muestra.
- `DATABASE_URL` se tratará como secreto: no debe aparecer en los logs.
- La clave de la base debe usar solo letras, números y guiones, porque va dentro de una URL.

## Diferencias conocidas entre entornos

| Diferencia | Riesgo | Cómo lo vamos a controlar |
|---|---|---|
| SQLite en local y en pruebas, PostgreSQL 16 en preproducción y producción | Algo que funciona en SQLite puede fallar en PostgreSQL: tipos, restricciones, mayúsculas y tildes (`lower()` de SQLite solo convierte ASCII) | Comparar los nombres de categoría en Python y no en SQL; que las pruebas también puedan correr contra PostgreSQL 16 definiendo `DATABASE_URL`; ensayar en preproducción antes de producción |
| En dev la base vive en memoria | Al reiniciar la API se pierden los datos creados a mano | Es lo esperado: los datos de ejemplo se cargarán solos al arrancar. Los datos que deban durar irán a preproducción (volumen persistente) |
| Windows (local) y Linux (contenedores y CI) | Rutas y saltos de línea distintos | Construir las rutas con `pathlib` y usar en Docker y en la CI una imagen Linux fija (`python:3.12-slim`, Ubuntu) |
| `/docs` deshabilitado en producción | Nadie puede probar desde el navegador en producción | Las pruebas manuales se harán en local o en preproducción |
| Las tablas se crean al arrancar (`create_all`) | Si cambia una tabla existente, no se actualiza sola | Mientras no haya datos reales es suficiente. Antes de producción se agregarán migraciones con Alembic (Unidad 2) |

## Configuración del IDE

Los tres usamos lo mismo para trabajar en local. Completado por Carlos Hernández.

### Qué instala cada integrante

| Herramienta | Versión | Dónde |
|---|---|---|
| Visual Studio Code | La última | https://code.visualstudio.com |
| Extensión **Python** (de Microsoft) | La última | Pestaña Extensiones de VS Code |
| Extensión **GitHub Pull Requests** (de GitHub) | La última | Pestaña Extensiones de VS Code. Sirve para abrir el PR desde el IDE, como pide el taller |
| Python | **3.12.x**, la misma para los tres | https://www.python.org/downloads/ (marcar «Add Python to PATH»). En Linux, el paquete `python3.12` de la distribución o `uv python install 3.12` |
| Git | La última | https://git-scm.com |

### Pasos

1. **Clonar desde VS Code:** `Ctrl+Shift+P` → *Git: Clone* → `https://github.com/gomiiDev/VozGasto.git`.
2. **Configurar Git con tu nombre**, una sola vez, para que los commits salgan a tu nombre:
   ```bash
   git config --global user.name "Tu Nombre"
   git config --global user.email "tu-correo-de-github"
   ```
3. **Crear el entorno virtual** en `backend/` y elegirlo en VS Code (*Python: Select Interpreter* → `.venv`):
   ```bash
   cd backend
   py -3.12 -m venv .venv           # Linux o macOS: python3.12 -m venv .venv
   .venv\Scripts\activate           # Linux o macOS: source .venv/bin/activate
   pip install -r requirements-dev.txt
   ```
4. **Codificación UTF-8:** viene por defecto en VS Code. Se comprueba en la barra de estado de abajo, que debe decir `UTF-8`.

Git se usa desde el panel *Source Control* (`Ctrl+Shift+G`): ramas, commits, push y pull. Los conflictos se resuelven con el botón *Resolve in Merge Editor*.

### Verificación

Cada integrante marca solo lo que comprobó en su máquina.

| Integrante | VS Code | `python --version` | UTF-8 | Git con nombre |
|---|---|---|---|---|
| Antonio Revilla | ✔ 1.148.0 | 3.12.7 | ✔ | ✔ (RevillaA) |
| Carlos Hernández | ✔ 1.148 | 3.12.16 | ✔ | ✔ |
| Carlos Granda | ✔ 1.147 | 3.12.10 | ✔ | ✔ |

## Entorno de pruebas

Responsable: Carlos Granda. Metas de calidad en [docs/06-pruebas/](../06-pruebas/).

### Qué es y cómo se activa

- Perfil **`test`**. `tests/conftest.py` lo fija antes de importar la aplicación, igual que `@ActiveProfiles("test")` en Spring.
- Base **SQLite en memoria**: cada prueba crea una aplicación nueva con una base vacía, que solo tiene las 8 categorías predefinidas. Las pruebas no dependen unas de otras ni del orden en que se ejecutan.
- No se cargan datos de ejemplo, `/docs` está habilitado y el log solo muestra advertencias.

### Cómo se ejecuta

```bash
cd backend
pytest                               # todas las pruebas, con reporte de cobertura
pytest tests/unit                    # solo las unitarias (servicio, repositorio y configuración)
pytest tests/integration             # solo las de la API (HTTP real con TestClient)
pytest -k categorias -v              # filtrar por nombre
```

`pytest` falla si la cobertura de `app/` baja de **70 %** (RNF8; configurado en `pyproject.toml`). El estilo se revisa con `ruff check .` y `ruff format --check .`.

### Niveles de prueba

| Nivel | Carpeta | Qué prueba | Base |
|---|---|---|---|
| Unitarias | `tests/unit/` | Reglas del servicio con un repositorio falso, repositorio y DTO, perfiles de configuración y datos iniciales | Ninguna o SQLite en memoria |
| Integración | `tests/integration/` | Los endpoints por HTTP: códigos 200, 201, 400, 404, 405, 409 y 500, Problem Details y cabeceras | SQLite en memoria |

### En la integración continua (CI)

[`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) corre en cada PR a `main`, sin depender de la computadora de ningún integrante:

| Job | Qué ejecuta |
|---|---|
| Backend (FastAPI) | `ruff check .`, `ruff format --check .`, `pytest` con SQLite, `alembic upgrade head` y `alembic check`, y `pytest` otra vez con PostgreSQL 16 |
| Móvil (Flutter) | `dart format`, `flutter analyze` y `flutter test` |

`alembic check` falla si alguien cambia un modelo y olvida su migración. Las pruebas usan PostgreSQL cuando se define `TEST_DATABASE_URL`; `tests/conftest.py` borra esa base antes de cada prueba, así que debe ser exclusiva para pruebas.

### En la entrega continua (CD)

[`.github/workflows/cd.yml`](../../.github/workflows/cd.yml) corre con cada cambio en `main`. Repite la CI y, solo si pasa:

- Construye la API, la arranca con Docker Compose y PostgreSQL 16 y, si `/api/salud` responde, publica la imagen `ghcr.io/gomiidev/vozgasto-api` (etiquetas `latest` y el commit).
- Compila el APK debug y lo deja 30 días como artefacto `vozgasto-apk-debug` en la pestaña *Actions*. Cada compilación se firma con una clave de depuración distinta: para instalar una nueva hay que desinstalar la anterior.

Todavía no despliega en un servidor: ese paso se agrega cuando exista producción.
