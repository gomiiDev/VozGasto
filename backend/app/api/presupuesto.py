"""Controladores de presupuesto: resumen del mes y límites por categoría."""

from typing import Annotated

from fastapi import APIRouter, Depends, Path, Query, Response, status

from app.api.categorias import ERROR_400, ERROR_404, ERROR_409
from app.api.dependencias import exigir_permiso, obtener_presupuesto_service
from app.core.periodo import ANIO_MAXIMO, ANIO_MINIMO, mes_actual
from app.schemas.presupuesto import (
    LimiteCambioRequest,
    LimiteRequest,
    LimiteResponse,
    ResumenMesResponse,
)
from app.services.presupuesto_service import PresupuestoService

RUTA_LIMITES = "/api/limites"
router = APIRouter(tags=["Presupuesto"])

Servicio = Annotated[PresupuestoService, Depends(obtener_presupuesto_service)]
IdLimite = Annotated[int, Path(gt=0, description="Identificador del límite")]
Anio = Annotated[int | None, Query(ge=ANIO_MINIMO, le=ANIO_MAXIMO)]
Mes = Annotated[int | None, Query(ge=1, le=12)]
ESCRIBIR = [Depends(exigir_permiso("presupuesto:escribir"))]


def _periodo(anio: int | None, mes: int | None) -> tuple[int, int]:
    anio_actual, mes_hoy = mes_actual()
    return anio or anio_actual, mes or mes_hoy


@router.get(
    "/api/presupuesto",
    summary="Saldo disponible total y por categoría del mes",
    responses=ERROR_400,
)
def resumen(servicio: Servicio, anio: Anio = None, mes: Mes = None) -> ResumenMesResponse:
    return servicio.resumen(*_periodo(anio, mes))


@router.get(RUTA_LIMITES, summary="Límites por categoría del mes", responses=ERROR_400)
def listar_limites(servicio: Servicio, anio: Anio = None, mes: Mes = None) -> list[LimiteResponse]:
    return servicio.listar_limites(*_periodo(anio, mes))


@router.post(
    RUTA_LIMITES,
    status_code=status.HTTP_201_CREATED,
    summary="Definir el límite de una categoría en un mes",
    responses={**ERROR_400, **ERROR_404, **ERROR_409},
    dependencies=ESCRIBIR,
)
def crear_limite(datos: LimiteRequest, servicio: Servicio, response: Response) -> LimiteResponse:
    creado = servicio.crear_limite(datos)
    response.headers["Location"] = f"{RUTA_LIMITES}/{creado.id}"
    return creado


@router.put(
    RUTA_LIMITES + "/{limite_id}",
    summary="Cambiar el monto de un límite",
    responses={**ERROR_400, **ERROR_404},
    dependencies=ESCRIBIR,
)
def cambiar_limite(
    limite_id: IdLimite, datos: LimiteCambioRequest, servicio: Servicio
) -> LimiteResponse:
    return servicio.cambiar_limite(limite_id, datos)


@router.delete(
    RUTA_LIMITES + "/{limite_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Quitar un límite",
    responses={**ERROR_400, **ERROR_404},
    dependencies=ESCRIBIR,
)
def eliminar_limite(limite_id: IdLimite, servicio: Servicio) -> Response:
    servicio.eliminar_limite(limite_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
