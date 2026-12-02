"""Configuración común de las pruebas: activa el perfil test (equivale a @ActiveProfiles).

Por defecto usan SQLite en memoria. Si DATABASE_URL apunta a PostgreSQL (job de la CI),
las mismas pruebas corren contra PostgreSQL 16 y la base se limpia antes de cada prueba.
"""

import os

os.environ["APP_ENV"] = "test"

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
def cliente() -> Iterator[TestClient]:
    """Cliente HTTP con una base vacía (solo predefinidas) para cada prueba."""
    get_settings.cache_clear()
    _limpiar_base_persistente()
    with TestClient(crear_app(get_settings())) as cliente_http:
        yield cliente_http
