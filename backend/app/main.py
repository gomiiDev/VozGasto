"""Punto de entrada de la API de Voz Gasto."""

import logging
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from fastapi import FastAPI

from app.api import categorias, salud
from app.core.config import Settings, get_settings
from app.core.database import Base, crear_engine, crear_fabrica_sesiones
from app.core.datos_iniciales import cargar_datos_ejemplo, cargar_predefinidas
from app.core.seguridad import agregar_cabeceras_seguridad
from app.exceptions.manejadores import registrar_manejadores
from app.models import categoria  # noqa: F401  (registra la tabla en Base.metadata)

logger = logging.getLogger("vozgasto")


def crear_app(settings: Settings | None = None) -> FastAPI:
    settings = settings or get_settings()
    logging.basicConfig(level=settings.nivel_log)

    @asynccontextmanager
    async def ciclo_de_vida(app: FastAPI) -> AsyncIterator[None]:
        engine = crear_engine(settings)
        Base.metadata.create_all(engine)
        fabrica = crear_fabrica_sesiones(engine)
        with fabrica() as sesion:
            cargar_predefinidas(sesion)
            if settings.cargar_datos_ejemplo:
                cargar_datos_ejemplo(sesion, settings.usuario_demo_id)
        app.state.fabrica_sesiones = fabrica
        logger.info("Voz Gasto iniciado con el perfil '%s'", settings.app_env)
        yield
        engine.dispose()

    docs = settings.docs_habilitada
    app = FastAPI(
        title="Voz Gasto API",
        version="0.1.0",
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
    app.include_router(categorias.router)
    return app


app = crear_app()
