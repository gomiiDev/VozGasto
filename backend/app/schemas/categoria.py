"""DTO de Categoría: lo que entra y sale por la API."""

from typing import Annotated

from pydantic import BaseModel, ConfigDict, StringConstraints

from app.models.categoria import LONGITUD_MAXIMA_NOMBRE, Categoria, EstadoCategoria

LONGITUD_MINIMA_NOMBRE = 2
PATRON_NOMBRE = r"^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+( [A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+)*$"

NombreCategoria = Annotated[
    str,
    StringConstraints(
        strip_whitespace=True,
        min_length=LONGITUD_MINIMA_NOMBRE,
        max_length=LONGITUD_MAXIMA_NOMBRE,
        pattern=PATRON_NOMBRE,
    ),
]


class CategoriaRequest(BaseModel):
    """Datos para crear o renombrar una categoría personalizada."""

    model_config = ConfigDict(
        extra="forbid",
        json_schema_extra={"examples": [{"nombre": "Viajes"}]},
    )

    nombre: NombreCategoria


class CategoriaResponse(BaseModel):
    """Categoría tal como la ve el cliente. No expone el usuario dueño."""

    id: int
    nombre: str
    predefinida: bool
    estado: EstadoCategoria

    @classmethod
    def desde(cls, categoria: Categoria) -> "CategoriaResponse":
        return cls(
            id=categoria.id,
            nombre=categoria.nombre,
            predefinida=categoria.predefinida,
            estado=categoria.estado,
        )
