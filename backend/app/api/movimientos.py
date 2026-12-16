"""Controlador de Movimientos: traduce HTTP al servicio. No contiene reglas de negocio."""

from typing import Annotated

from fastapi import APIRouter, Depends, Path, Query, Response, status

from app.api.categorias import ERROR_400, ERROR_404, ERROR_409
from app.api.dependencias import exigir_permiso, obtener_movimiento_service
from app.core.periodo import ANIO_MAXIMO, ANIO_MINIMO, mes_actual
from app.models.movimiento import TipoMovimiento
from app.schemas.movimiento import MovimientoRequest, MovimientoResponse
from app.services.movimiento_service import MovimientoService

RUTA_BASE = "/api/movimientos"
router = APIRouter(prefix=RUTA_BASE, tags=["Movimientos"])

Servicio = Annotated[MovimientoService, Depends(obtener_movimiento_service)]
IdMovimiento = Annotated[int, Path(gt=0, description="Identificador del movimiento")]
ESCRIBIR = [Depends(exigir_permiso("movimientos:escribir"))]


@router.get("", summary="Historial del mes, filtrable por tipo y categoría", responses=ERROR_400)
def listar(
    servicio: Servicio,
    anio: Annotated[int | None, Query(ge=ANIO_MINIMO, le=ANIO_MAXIMO)] = None,
    mes: Annotated[int | None, Query(ge=1, le=12)] = None,
    tipo: TipoMovimiento | None = None,
    categoria_id: Annotated[int | None, Query(gt=0)] = None,
) -> list[MovimientoResponse]:
    anio_actual, mes_hoy = mes_actual()
    return servicio.listar(anio or anio_actual, mes or mes_hoy, tipo, categoria_id)


@router.get(
    "/{movimiento_id}", summary="Obtener un movimiento", responses={**ERROR_400, **ERROR_404}
)
def obtener(movimiento_id: IdMovimiento, servicio: Servicio) -> MovimientoResponse:
    return servicio.obtener(movimiento_id)


@router.post(
    "",
    status_code=status.HTTP_201_CREATED,
    summary="Registrar un ingreso o un gasto",
    responses={**ERROR_400, **ERROR_404, **ERROR_409},
    dependencies=ESCRIBIR,
)
def crear(datos: MovimientoRequest, servicio: Servicio, response: Response) -> MovimientoResponse:
    creado = servicio.crear(datos)
    response.headers["Location"] = f"{RUTA_BASE}/{creado.id}"
    return creado


@router.put(
    "/{movimiento_id}",
    summary="Editar un movimiento",
    responses={**ERROR_400, **ERROR_404, **ERROR_409},
    dependencies=ESCRIBIR,
)
def actualizar(
    movimiento_id: IdMovimiento, datos: MovimientoRequest, servicio: Servicio
) -> MovimientoResponse:
    return servicio.actualizar(movimiento_id, datos)


@router.delete(
    "/{movimiento_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Eliminar un movimiento",
    responses={**ERROR_400, **ERROR_404},
    dependencies=ESCRIBIR,
)
def eliminar(movimiento_id: IdMovimiento, servicio: Servicio) -> Response:
    servicio.eliminar(movimiento_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
