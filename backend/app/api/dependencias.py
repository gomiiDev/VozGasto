"""Dependencias compartidas por los controladores."""

from collections.abc import Iterator
from typing import Annotated

from fastapi import Depends, Request
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import sesion_por_peticion
from app.repositories.categoria_repository import CategoriaRepository
from app.services.categoria_service import CategoriaService


def obtener_settings(request: Request) -> Settings:
    return request.app.state.settings


def obtener_sesion(request: Request) -> Iterator[Session]:
    yield from sesion_por_peticion(request.app.state.fabrica_sesiones)


def obtener_categoria_service(
    sesion: Annotated[Session, Depends(obtener_sesion)],
    settings: Annotated[Settings, Depends(obtener_settings)],
) -> CategoriaService:
    return CategoriaService(CategoriaRepository(sesion), settings.usuario_demo_id)
