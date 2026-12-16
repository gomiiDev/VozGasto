"""Configuración común de las pruebas: activa el perfil test (equivale a @ActiveProfiles).

Por defecto usan SQLite en memoria. Si DATABASE_URL apunta a PostgreSQL (job de la CI),
las mismas pruebas corren contra PostgreSQL 16 y la base se limpia antes de cada prueba.
"""

import os

os.environ["APP_ENV"] = "test"
if os.environ.get("TEST_DATABASE_URL"):
    os.environ["DATABASE_URL"] = os.environ["TEST_DATABASE_URL"]
if os.environ.get("DATABASE_URL", "sqlite").startswith("postgresql") and not os.environ.get(
    "TEST_DATABASE_URL"
):
    raise RuntimeError("Las pruebas destructivas requieren TEST_DATABASE_URL de una base exclusiva")

from collections.abc import Iterator  # noqa: E402

import pytest  # noqa: E402
from fastapi.testclient import TestClient  # noqa: E402

from app.core.config import get_settings  # noqa: E402
from app.core.database import Base, crear_engine  # noqa: E402
from app.main import crear_app  # noqa: E402


def _limpiar_base_persistente() -> None:
    settings = get_settings()
    if settings.database_url.get_secret_value().startswith("sqlite"):
        return  # en memoria: cada aplicación nace con una base vacía
    engine = crear_engine(settings)
    Base.metadata.drop_all(engine)
    engine.dispose()


@pytest.fixture
def cliente_anonimo() -> Iterator[TestClient]:
    """Cliente HTTP con una base vacía (solo predefinidas) para cada prueba."""
    get_settings.cache_clear()
    _limpiar_base_persistente()
    with TestClient(crear_app(get_settings())) as cliente_http:
        yield cliente_http


@pytest.fixture
def cliente(cliente_anonimo) -> TestClient:
    respuesta = cliente_anonimo.post(
        "/api/auth/registro",
        json={
            "nombre": "Usuario de prueba",
            "correo": "pruebas@example.com",
            "contrasena": "PruebaSegura123",
        },
    )
    assert respuesta.status_code == 201, respuesta.text
    cliente_anonimo.headers["Authorization"] = f"Bearer {respuesta.json()['access_token']}"
    return cliente_anonimo
