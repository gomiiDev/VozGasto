"""Conexión a la base de datos y sesión por petición."""

from collections.abc import Iterator

from sqlalchemy import create_engine
from sqlalchemy.engine import Engine
from sqlalchemy.orm import DeclarativeBase, Session, sessionmaker
from sqlalchemy.pool import StaticPool

from app.core.config import Settings


class Base(DeclarativeBase):
    """Clase base de todas las entidades."""


def crear_engine(settings: Settings) -> Engine:
    url = settings.database_url.get_secret_value()
    if url.startswith("sqlite") and ":memory:" in url:
        # SQLite en memoria (dev y test): una sola conexión compartida para que todas
        # las peticiones vean la misma base mientras la aplicación está viva.
        return create_engine(url, connect_args={"check_same_thread": False}, poolclass=StaticPool)
    return create_engine(url, pool_pre_ping=True)


def crear_fabrica_sesiones(engine: Engine) -> sessionmaker[Session]:
    return sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)


def sesion_por_peticion(fabrica: sessionmaker[Session]) -> Iterator[Session]:
    with fabrica() as sesion:
        try:
            yield sesion
        except Exception:
            sesion.rollback()
            raise
