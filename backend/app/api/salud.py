"""Endpoint de salud: permite comprobar que la API está viva (Docker, CI, monitoreo)."""

from typing import Annotated

from fastapi import APIRouter, Depends
from pydantic import BaseModel

from app.api.dependencias import obtener_settings
from app.core.config import Settings

router = APIRouter(prefix="/api/salud", tags=["Salud"])


class SaludResponse(BaseModel):
    estado: str
    entorno: str


@router.get("", response_model=SaludResponse, summary="Estado de la API")
def salud(settings: Annotated[Settings, Depends(obtener_settings)]) -> SaludResponse:
    return SaludResponse(estado="ok", entorno=settings.app_env)
