# Hoja de decisiones · Avance 1 de Voz Gasto

Taller grupal del segundo parcial: entornos, construcción (build) y dependencias, y primer módulo CRUD.
La llenamos los tres integrantes antes de escribir código, con la propuesta, los casos de uso (Tarea 3) y el modelo E-R ([docs/05-arquitectura/](../05-arquitectura/)) a la vista.

- **Grupo:** 4 · NRC 36848
- **Integrantes:** Antonio Revilla, Carlos Hernández y Carlos Granda
- **Fecha:** 29-11-2026

## 1. Decisiones del proyecto

| Decisión | Voz Gasto |
|---|---|
| Problema y usuario principal | Los adultos jóvenes de 18 a 30 años no registran sus gastos porque anotarlos a mano es tedioso, y se quedan sin dinero antes de fin de mes. Voz Gasto les permite registrar ingresos y gastos por voz y controlarlos frente a un presupuesto mensual. Lo usa el **usuario registrado** (A2). |
| Tecnología (arquitectura aprobada) | Backend **FastAPI · Python 3.12** en capas, **PostgreSQL 16** y **Docker Compose** (ver [docs/05-arquitectura/](../05-arquitectura/)). Según el Anexo F del enunciado, usamos las herramientas equivalentes de Python en lugar de Maven y Spring Boot (ver sección 3). |
| Paquete base | `backend/app` (paquete `app`), con los subpaquetes `api`, `services`, `repositories`, `models`, `schemas`, `exceptions` y `core` |
| Entidad principal de este avance (del modelo E-R) | **Categoría** |
| Atributos (mínimo 4) y tipo | `id` (entero, generado) · `nombre` (texto, máx. 40) · `predefinida` (booleano) · `usuario_id` (entero; nulo en las predefinidas) · `estado` (enum `ACTIVA`, `ELIMINADA`) |
| Atributo único o estado | `estado`: `ACTIVA` o `ELIMINADA` (baja lógica). `nombre` es único entre las categorías activas que ve un usuario (las predefinidas y las suyas), sin distinguir mayúsculas ni tildes. |
| Validaciones de entrada (mínimo 2) | `nombre` obligatorio, sin espacios sobrantes, de 2 a 40 caracteres, solo letras (con tildes y ñ) y un espacio entre palabras. El cuerpo no acepta campos extra (por ejemplo, no se puede enviar `usuario_id`). El id de la ruta debe ser un entero mayor que 0. |
| Reglas de negocio (de la propuesta o de un caso de uso) | 1) **No se repite el nombre** de una categoría activa: «Ya existe esa categoría» (HU7, CU05 4a). 2) **Las predefinidas no se renombran ni se eliminan** (RN4, RF8, CU05 4b). 3) Una categoría eliminada no se vuelve a modificar. 4) **Un usuario solo ve sus categorías y las predefinidas**: las de otro usuario responden 404 sin revelar que existen (RN6, RNF2, CU05 4c). |
| Casos de uso que cubre | CU05 Gestionar categorías (RF7, RF8, HU7) |
| Endpoints | `/api/categorias`: `GET` (filtro opcional `?estado=`), `GET /{id}`, `POST`, `PUT /{id}` (renombrar), `PATCH /{id}/baja` (eliminar con baja lógica) |
| Datos iniciales | **Todos los entornos:** las 8 predefinidas de RF7 (Alimentación, Transporte, Vivienda, Servicios, Entretenimiento, Salud, Educación y Otros). **Solo dev, 3 registros de ejemplo:** Mascotas, Gimnasio y Regalos, del usuario demo. |
| Operación central (solo nombrarla; es la entrega final) | **Registrar un movimiento** (ingreso o gasto, manual o por voz con confirmación) que actualiza el saldo y evalúa el límite de la categoría: CU06, CU07, CU10 y CU15 |

## 2. Decisiones que tomamos y por qué

1. **Categoría y no Movimiento.** Movimiento cruza Usuario, Categoría y Límite mensual, y es la base de la operación central, que se hace en la entrega final con pruebas primero. Categoría tiene su propio caso de uso de gestión (CU05) y reglas claras (RN4, RN6), así que es la entidad del modelo E-R que mejor encaja con este avance.
2. **Baja lógica (`estado`).** RN4 pide que, al eliminar una personalizada, sus movimientos pasen a Otros, y RN8 que se retire su límite. Como Movimiento y Límite mensual todavía no existen, la categoría se marcará como `ELIMINADA` en lugar de borrarla. Así no se pierde historial y la reasignación se agrega cuando existan esas entidades. El nombre de una categoría eliminada se podrá volver a usar.
3. **Usuario demo temporal.** El inicio de sesión con JWT (HU2, CU02) llega en el sprint 2. Mientras tanto, la API trabajará en nombre de `USUARIO_DEMO_ID` (configurable). Las consultas filtrarán por usuario desde el inicio (RN6), así que al conectar JWT solo cambiará de dónde sale ese id.
4. **El nombre se compara en Python, no en SQL.** `lower()` de SQLite solo convierte ASCII. Si comparáramos en SQL, «ALIMENTACIÓN» sería distinto de «Alimentación» en local, pero igual en PostgreSQL. Por eso normalizaremos en Python (sin tildes ni mayúsculas), para que la regla dé el mismo resultado en todos los entornos.
5. **400 para datos inválidos.** FastAPI responde 422 por defecto. Lo cambiaremos a 400 para cumplir el contrato del taller. Todos los errores usarán Problem Details (RFC 9457, `application/problem+json`), el mismo formato que `ProblemDetail` de Spring.
6. **Un PR por parte.** El enunciado pide que cada parte termine con un PR revisado por otro integrante, así que usamos tres. Cada parte la lidera y la abre un integrante, y en la Parte 3 cada uno sube un commit con lo que le asigna la sección 4 del enunciado, en orden y sin intercalar. Las ramas usan los nombres del enunciado (`feature/entornos`, `feature/esqueleto`, `feature/categorias`). Cada PR lleva su `Closes #N`. El PR 1 y el PR 2 se fusionan con **Squash and merge**, como dice CONTRIBUTING.md. El PR 3 se fusiona con **merge commit**, para conservar en `main` el commit de cada integrante (el taller pide commits de los tres).

## 3. Equivalencias con el enunciado (Anexo F)

| En el taller (Java) | En Voz Gasto (Python, arquitectura aprobada) |
|---|---|
| Maven y `pom.xml` | pip con `requirements.txt` y `requirements-dev.txt`, y configuración en `pyproject.toml` |
| Maven Wrapper (`mvnw`): misma versión para todos | `.python-version` (3.12) y versiones fijas (`==`) en los requirements |
| `./mvnw clean verify` | `pip install -r requirements-dev.txt` → `ruff check .` → `ruff format --check .` → `pytest` (con cobertura de al menos 70 %, RNF8) |
| `./mvnw spring-boot:run` | `uvicorn app.main:app --reload` |
| `./mvnw dependency:tree` | `pipdeptree` |
| Alcances compile / runtime / test | `requirements.txt` (ejecución; `psycopg` solo se carga en tiempo de ejecución) / `requirements-dev.txt` (pruebas y herramientas) |
| Perfiles dev, test y prod | `APP_ENV=dev\|test\|prod` con `env/base.env` + `env/<perfil>.env`; las variables de entorno reales siempre ganan |
| `@ActiveProfiles("test")` | `tests/conftest.py` fija `APP_ENV=test` |
| H2 en memoria | SQLite en memoria (incluido en Python, no se instala nada) |
| Swagger UI (springdoc) | Swagger UI de FastAPI en `/docs` (OpenAPI en `/openapi.json`) |
| Consola H2 | No se usa: en dev la base vive en memoria y se inspecciona desde `/docs`; en preproducción, con `docker compose exec db psql` |
| `@RestControllerAdvice` + `ProblemDetail` | `app/exceptions/manejadores.py` con `@app.exception_handler` y respuestas `application/problem+json` |
| `@Profile("dev")` + `CommandLineRunner` | `app/core/datos_iniciales.py`, que se ejecuta al arrancar solo si `CARGAR_DATOS_EJEMPLO=true` (solo en `env/dev.env`) |
| `JpaRepository` y consultas derivadas | Repositorio con SQLAlchemy 2: `listar(usuario, estado)`, `buscar_visible(id, usuario)`, `existe_nombre_activo(...)` |
| Record DTO con `@NotBlank` y `@Size` | Modelos de Pydantic con `StringConstraints` (`min_length`, `max_length`, `pattern`) |

## 4. Organización del grupo

Cada integrante lidera una parte, pero los tres programan y los tres revisan. El líder de una parte no aprueba su propio PR.

| Rol | Integrante | Lidera | En la Parte 3 se encarga de | Revisa los PR de |
|---|---|---|---|---|
| Integrante 1 · Entornos e integración | Antonio Revilla | Parte 1 | Datos de ejemplo, pruebas en Swagger UI y README | Carlos Hernández |
| Integrante 2 · Construcción | Carlos Hernández | Parte 2 | Entidad, repositorio y DTO | Carlos Granda |
| Integrante 3 · API | Carlos Granda | Parte 3 | Servicio, controlador y manejo de errores | Antonio Revilla |

## 5. Plan de pull requests

La arquitectura aprobada ya entró antes del taller, con su propio PR (`docs/arquitectura-final`).

| PR | Parte | Rama | Abre | Revisa | Contenido |
|---|---|---|---|---|---|
| 1 | Parte 1 · Entornos y Git en el IDE | `feature/entornos` | Antonio | Carlos Granda | Esta hoja, `ENTORNOS.md` y una línea del README (primer lado del conflicto) |
| 2 | Parte 2 · Esqueleto y perfiles | `feature/esqueleto` | Carlos Hernández | Antonio | Proyecto FastAPI en capas, perfiles, dependencias y README del backend. Hernández resuelve en el IDE el conflicto del README con `main` y completa la sección «Configuración del IDE» de `ENTORNOS.md` |
| 3 | Parte 3 · Módulo Categorías | `feature/categorias` | Carlos Granda | Carlos Hernández | Un commit de cada integrante, en orden: Hernández (entidad, repositorio y DTO) → Antonio (datos de ejemplo y README) → Granda (servicio, controlador, manejo de errores y sección «Entorno de pruebas» de `ENTORNOS.md`) |

Al final, el Integrante 1 ejecuta la tabla de respuestas en Swagger UI para las evidencias del informe.
