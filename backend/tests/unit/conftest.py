"""Fixtures de las pruebas unitarias de la capa de datos."""

from collections.abc import Iterator

import pytest
from sqlalchemy import create_engine
from sqlalchemy.orm import Session
from sqlalchemy.pool import StaticPool

from app.core.database import Base
from app.models import categoria  # noqa: F401  (registra la tabla)
from app.models.usuario import Usuario


@pytest.fixture
def sesion() -> Iterator[Session]:
    """Sesión sobre una base SQLite en memoria, vacía en cada prueba."""
    engine = create_engine(
        "sqlite+pysqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(engine)
    with Session(engine) as sesion_bd:
        sesion_bd.add_all(
            [
                Usuario(nombre="Uno", correo="uno@example.com", contrasena_hash="no-usado"),
                Usuario(nombre="Dos", correo="dos@example.com", contrasena_hash="no-usado"),
            ]
        )
        sesion_bd.commit()
        yield sesion_bd
    engine.dispose()
