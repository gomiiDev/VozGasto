"""Punto de entrada de la API de Voz Gasto."""

import logging
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from anyio import to_thread
from fastapi import FastAPI

from app.api import auth, categorias, movimientos, presupuesto, salud, voz
from app.core.config import Settings, get_settings
from app.core.database import (
    Base,
    crear_engine,
    crear_fabrica_sesiones,
    es_sqlite_en_memoria,
)
from app.core.datos_iniciales import cargar_predefinidas
from app.core.seguridad import agregar_cabeceras_seguridad
from app.exceptions.manejadores import registrar_manejadores
from app.models import (
    categoria,  # noqa: F401  (registra la tabla en Base.metadata)
    limite,  # noqa: F401
    movimiento,  # noqa: F401
    usuario,  # noqa: F401
)

logger = logging.getLogger("vozgasto")


def crear_app(settings: Settings | None = None) -> FastAPI:
    settings = settings or get_settings()
    logging.basicConfig(level=settings.nivel_log)

    @asynccontextmanager
    async def ciclo_de_vida(app: FastAPI) -> AsyncIterator[None]:
        engine = crear_engine(settings)
        if es_sqlite_en_memoria(settings.database_url.get_secret_value()):
            # La base en memoria es una sola conexión: si dos hilos la usan a la vez el
            # proceso se cae. Con un solo hilo de trabajo las consultas van en fila.
            to_thread.current_default_thread_limiter().total_tokens = 1
        if settings.crear_tablas_auto:
            Base.metadata.create_all(engine)
        fabrica = crear_fabrica_sesiones(engine)
        with fabrica() as sesion:
            cargar_predefinidas(sesion)
        app.state.fabrica_sesiones = fabrica
        logger.info("Voz Gasto iniciado con el perfil '%s'", settings.app_env)
        yield
        engine.dispose()

    docs = settings.docs_habilitada
    app = FastAPI(
        title="Voz Gasto API",
        version="0.2.0",
        description="API REST de Voz Gasto. Arquitectura en capas: api → services → repositories.",
        lifespan=ciclo_de_vida,
        docs_url="/docs" if docs else None,
        redoc_url="/redoc" if docs else None,
        openapi_url="/openapi.json" if docs else None,
    )
    app.state.settings = settings
    agregar_cabeceras_seguridad(app)
    registrar_manejadores(app)
    app.include_router(salud.router)
    app.include_router(auth.router)
    app.include_router(categorias.router)
    app.include_router(movimientos.router)
    app.include_router(presupuesto.router)
    app.include_router(voz.router)
    return app


app = crear_app()
