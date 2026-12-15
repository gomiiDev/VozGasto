"""DTO de Movimiento: lo que entra y sale por la API."""

from datetime import date
from decimal import Decimal
from typing import Annotated, Self

from pydantic import BaseModel, ConfigDict, Field, StringConstraints, model_validator

from app.models.movimiento import (
    LONGITUD_MAXIMA_DESCRIPCION,
    LONGITUD_MAXIMA_FUENTE,
    MONTO_MAXIMO,
    Movimiento,
    OrigenMovimiento,
    TipoMovimiento,
)

# RN1: en dólares, mayor que 0, máximo 10 000 y hasta 2 decimales.
Monto = Annotated[Decimal, Field(gt=0, le=MONTO_MAXIMO, max_digits=7, decimal_places=2)]
Fuente = Annotated[
    str, StringConstraints(strip_whitespace=True, min_length=2, max_length=LONGITUD_MAXIMA_FUENTE)
]
Descripcion = Annotated[
    str, StringConstraints(strip_whitespace=True, max_length=LONGITUD_MAXIMA_DESCRIPCION)
]


class MovimientoRequest(BaseModel):
    """Datos para registrar o editar un ingreso (RF3) o un gasto (RF4)."""

    model_config = ConfigDict(
        extra="forbid",
        json_schema_extra={
            "examples": [
                {
                    "tipo": "GASTO",
                    "monto": 4.5,
                    "fecha": "2026-12-15",
                    "categoria_id": 1,
                    "descripcion": "Almuerzo",
                },
                {"tipo": "INGRESO", "monto": 450, "fecha": "2026-12-01", "fuente": "Sueldo"},
            ]
        },
    )

    tipo: TipoMovimiento
    monto: Monto
    fecha: date
    categoria_id: int | None = Field(default=None, gt=0)
    fuente: Fuente | None = None
    descripcion: Descripcion | None = None
    origen: OrigenMovimiento = OrigenMovimiento.MANUAL

    @model_validator(mode="after")
    def validar_segun_tipo(self) -> Self:
        if self.fecha > date.today():
            raise ValueError("No se aceptan fechas futuras")
        if self.tipo == TipoMovimiento.GASTO:
            if self.categoria_id is None:
                raise ValueError("Un gasto necesita una categoría")
            if self.fuente is not None:
                raise ValueError("Un gasto no lleva fuente")
        else:
            if self.fuente is None:
                raise ValueError("Un ingreso necesita una fuente")
            if self.categoria_id is not None:
                raise ValueError("Un ingreso no lleva categoría")
        if self.descripcion == "":
            self.descripcion = None
        return self


class MovimientoResponse(BaseModel):
    """Movimiento tal como lo ve el cliente. No expone el usuario dueño."""

    id: int
    tipo: TipoMovimiento
    monto: float
    fecha: date
    categoria_id: int | None
    categoria: str | None
    fuente: str | None
    descripcion: str | None
    origen: OrigenMovimiento

    @classmethod
    def desde(cls, movimiento: Movimiento) -> "MovimientoResponse":
        return cls(
            id=movimiento.id,
            tipo=movimiento.tipo,
            monto=float(movimiento.monto),
            fecha=movimiento.fecha,
            categoria_id=movimiento.categoria_id,
            categoria=movimiento.categoria.nombre if movimiento.categoria else None,
            fuente=movimiento.fuente,
            descripcion=movimiento.descripcion,
            origen=movimiento.origen,
        )
