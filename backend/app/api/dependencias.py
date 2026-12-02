"""Dependencias compartidas por los controladores."""

from collections.abc import Iterator

from fastapi import Request
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import sesion_por_peticion


def obtener_settings(request: Request) -> Settings:
    return request.app.state.settings


def obtener_sesion(request: Request) -> Iterator[Session]:
    yield from sesion_por_peticion(request.app.state.fabrica_sesiones)
