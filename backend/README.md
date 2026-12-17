# Backend · FastAPI

API REST de Voz Gasto con arquitectura en capas cerradas (ver [docs/05-arquitectura/](../docs/05-arquitectura/)).
Responsable del área: Antonio Revilla. `nlp/` y `tests/`: Carlos Granda.

## Capas

| Carpeta | Capa | Equivale en Spring a | Responsabilidad |
|---|---|---|---|
| `app/api/` | Presentación | `controller` | Endpoints: reciben la petición HTTP, validan la entrada y responden. Sin reglas de negocio |
| `app/schemas/` | Presentación | `dto` | Datos de entrada y salida de la API (Pydantic) |
| `app/services/` | Negocio | `service` | Reglas de negocio y transacciones (RN1–RN9) |
| `app/nlp/` | Negocio | — | Extractor de tipo, monto, categoría y fecha de una frase |
| `app/repositories/` | Datos | `repository` | Consultas y escritura en la base de datos |
| `app/models/` | Datos | `model` | Entidades (SQLAlchemy) |
| `app/exceptions/` | Transversal | `exception` | Excepciones propias y su traducción a HTTP (Problem Details) |
| `app/core/` | Transversal | `config` | Perfiles, conexión a la base, seguridad y datos iniciales |
| `tests/` | — | `src/test` | Pruebas unitarias (`unit/`) y de integración (`integration/`) |

Regla: cada capa solo llama a la de abajo (`api` → `services` → `repositories`).

## Requisitos

- Python **3.12.x** (`.python-version`)
- Git y un IDE (ver [docs/proceso/ENTORNOS.md](../docs/proceso/ENTORNOS.md))

## Cómo compilar, probar y ejecutar

Desde la carpeta `backend/`:

```bash
# 1. Crear y activar el entorno virtual (una sola vez)
py -3.12 -m venv .venv            # Windows   (macOS/Linux: python3.12 -m venv .venv)
.venv\Scripts\activate            # Windows   (macOS/Linux: source .venv/bin/activate)

# 2. Instalar dependencias (equivale a que Maven descargue las del pom.xml)
pip install -r requirements-dev.txt

# 3. Verificar (equivale a ./mvnw clean verify): estilo + pruebas + cobertura ≥ 70 %
ruff check .
ruff format --check .
pytest

# 4. Ejecutar en local con el perfil dev (equivale a ./mvnw spring-boot:run)
uvicorn app.main:app --reload
```

- Swagger UI: http://localhost:8000/docs
- Estado de la API: http://localhost:8000/api/salud
- Otro puerto: `uvicorn app.main:app --reload --port 8001`

En dev la base vive en memoria y arranca con las 8 categorías predefinidas y 3 de ejemplo (Mascotas, Gimnasio y Regalos).

## Módulos

| Módulo | Ruta | Operaciones | Casos de uso |
|---|---|---|---|
| Salud | `/api/salud` | `GET` | — |
| Categorías | `/api/categorias` | `GET` (`?estado=ACTIVA\|ELIMINADA`), `GET /{id}`, `POST`, `PUT /{id}`, `PATCH /{id}/baja` | CU05 (RF7, RF8, RN4, RN6) |
| Movimientos | `/api/movimientos` | `GET` (`?anio&mes&tipo&categoria_id`), `GET /{id}`, `POST`, `PUT /{id}`, `DELETE /{id}` | CU06 a CU09, CU18 (RF3 a RF6, RF16, RN1, RN6) |
| Voz | `/api/voz/interpretar` | `POST`: convierte una frase en una propuesta, sin guardarla | CU10, CU11 (RF10, RN3) |

Los errores responden con Problem Details (`application/problem+json`): 400 datos inválidos, 404 no existe o es de otro usuario, 409 regla de negocio y 500 error inesperado, sin detalles internos.

## Herramientas equivalentes (Anexo F del taller)

El taller está escrito para Java y Spring Boot. Por la arquitectura aprobada usamos Python y FastAPI:

| En el taller (Java) | Lo que usamos |
|---|---|
| Maven, `pom.xml` y `mvnw` | pip con `requirements.txt` y `requirements-dev.txt` (versiones fijas), `pyproject.toml` y `.python-version` |
| `./mvnw clean verify` | `ruff check .`, `ruff format --check .` y `pytest` (cobertura ≥ 70 %) |
| `./mvnw spring-boot:run` | `uvicorn app.main:app --reload` |
| `./mvnw dependency:tree` | `pipdeptree` |
| Alcances compile / runtime / test | `requirements.txt` / `requirements-dev.txt` |
| Perfiles dev, test y prod | `APP_ENV` con `env/base.env` + `env/<perfil>.env` |
| H2 en memoria | SQLite en memoria (dev y test); PostgreSQL 16 en preproducción y producción |
| Swagger UI (springdoc) | Swagger UI de FastAPI en `/docs` |
| `@RestControllerAdvice` + `ProblemDetail` | `app/exceptions/manejadores.py` (Problem Details, RFC 9457) |
| `@Profile("dev")` + `CommandLineRunner` | `app/core/datos_iniciales.py` con `CARGAR_DATOS_EJEMPLO=true` solo en dev |

La tabla completa y el porqué están en [docs/proceso/DECISIONES.md](../docs/proceso/DECISIONES.md).

## Perfiles

El perfil se elige con `APP_ENV` (`dev` por defecto, `test` o `prod`). Los archivos están en `env/`. Las credenciales nunca van en esos archivos: llegan por variables de entorno. El detalle está en [docs/proceso/ENTORNOS.md](../docs/proceso/ENTORNOS.md).

## Dependencias

| Archivo | Alcance | Contenido |
|---|---|---|
| `requirements.txt` | Ejecución (compile + runtime) | FastAPI, Uvicorn, SQLAlchemy, pydantic-settings y el driver de PostgreSQL (solo se carga en preproducción y producción) |
| `requirements-dev.txt` | Solo desarrollo y pruebas (test) | pytest, pytest-cov, httpx, Ruff y pipdeptree |

Árbol de dependencias: `pipdeptree -p fastapi,sqlalchemy,psycopg`.
