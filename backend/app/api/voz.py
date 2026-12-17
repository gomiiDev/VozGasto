"""Controlador de voz: traduce HTTP al servicio. No contiene reglas de negocio."""

from typing import Annotated

from fastapi import APIRouter, Depends

from app.api.categorias import ERROR_400, ERROR_409
from app.api.dependencias import obtener_voz_service
from app.schemas.voz import FraseRequest, PropuestaResponse
from app.services.voz_service import VozService

router = APIRouter(prefix="/api/voz", tags=["Voz"])

Servicio = Annotated[VozService, Depends(obtener_voz_service)]


@router.post(
    "/interpretar",
    summary="Interpretar una frase dictada, sin guardarla",
    responses={**ERROR_400, **ERROR_409},
)
def interpretar(datos: FraseRequest, servicio: Servicio) -> PropuestaResponse:
    return servicio.interpretar(datos)
