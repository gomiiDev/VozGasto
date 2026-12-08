"""Controlador de Categorías: traduce HTTP al servicio. No contiene reglas de negocio."""

from typing import Annotated

from fastapi import APIRouter, Depends, Path, Response, status

from app.api.dependencias import exigir_permiso, obtener_categoria_service
from app.exceptions.manejadores import TIPO_CONTENIDO_PROBLEMA
from app.models.categoria import EstadoCategoria
from app.schemas.categoria import CategoriaRequest, CategoriaResponse
from app.services.categoria_service import CategoriaService

RUTA_BASE = "/api/categorias"
router = APIRouter(prefix=RUTA_BASE, tags=["Categorías"])

Servicio = Annotated[CategoriaService, Depends(obtener_categoria_service)]
IdCategoria = Annotated[int, Path(gt=0, description="Identificador de la categoría")]


def _problema(descripcion: str) -> dict:
    return {"description": descripcion, "content": {TIPO_CONTENIDO_PROBLEMA: {}}}


ERROR_400 = {status.HTTP_400_BAD_REQUEST: _problema("Datos inválidos")}
ERROR_404 = {status.HTTP_404_NOT_FOUND: _problema("No existe o es de otro usuario")}
ERROR_409 = {status.HTTP_409_CONFLICT: _problema("Viola una regla de negocio")}


@router.get("", summary="Listar categorías (predefinidas y propias)", responses=ERROR_400)
def listar(servicio: Servicio, estado: EstadoCategoria | None = None) -> list[CategoriaResponse]:
    return servicio.listar(estado)


@router.get(
    "/{categoria_id}", summary="Obtener una categoría", responses={**ERROR_400, **ERROR_404}
)
def obtener(categoria_id: IdCategoria, servicio: Servicio) -> CategoriaResponse:
    return servicio.obtener(categoria_id)


@router.post(
    "",
    status_code=status.HTTP_201_CREATED,
    summary="Crear una categoría personalizada",
    responses={**ERROR_400, **ERROR_409},
    dependencies=[Depends(exigir_permiso("categorias:escribir"))],
)
def crear(datos: CategoriaRequest, servicio: Servicio, response: Response) -> CategoriaResponse:
    creada = servicio.crear(datos)
    response.headers["Location"] = f"{RUTA_BASE}/{creada.id}"
    return creada


@router.put(
    "/{categoria_id}",
    summary="Renombrar una categoría personalizada",
    responses={**ERROR_400, **ERROR_404, **ERROR_409},
    dependencies=[Depends(exigir_permiso("categorias:escribir"))],
)
def renombrar(
    categoria_id: IdCategoria, datos: CategoriaRequest, servicio: Servicio
) -> CategoriaResponse:
    return servicio.renombrar(categoria_id, datos)


@router.patch(
    "/{categoria_id}/baja",
    summary="Eliminar (baja lógica) una categoría personalizada",
    responses={**ERROR_400, **ERROR_404, **ERROR_409},
    dependencies=[Depends(exigir_permiso("categorias:escribir"))],
)
def dar_de_baja(categoria_id: IdCategoria, servicio: Servicio) -> CategoriaResponse:
    return servicio.dar_de_baja(categoria_id)
