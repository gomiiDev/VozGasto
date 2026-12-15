"""DTO de presupuesto: límites por categoría y resumen del mes."""

import enum
from decimal import Decimal
from typing import Annotated

from pydantic import BaseModel, ConfigDict, Field

from app.core.periodo import ANIO_MAXIMO, ANIO_MINIMO
from app.models.limite import LimiteCategoria

MontoLimite = Annotated[Decimal, Field(gt=0, max_digits=7, decimal_places=2)]
Anio = Annotated[int, Field(ge=ANIO_MINIMO, le=ANIO_MAXIMO)]
Mes = Annotated[int, Field(ge=1, le=12)]


class NivelLimite(enum.StrEnum):
    """RF14: aviso al llegar al 80 % y al superar el límite."""

    NORMAL = "NORMAL"
    ALERTA = "ALERTA"
    EXCEDIDO = "EXCEDIDO"


class LimiteRequest(BaseModel):
    """Define el límite de una categoría en un mes (CU13)."""

    model_config = ConfigDict(
        extra="forbid",
        json_schema_extra={
            "examples": [{"categoria_id": 1, "anio": 2026, "mes": 12, "monto_limite": 120}]
        },
    )

    categoria_id: int = Field(gt=0)
    anio: Anio
    mes: Mes
    monto_limite: MontoLimite


class LimiteCambioRequest(BaseModel):
    """Cambia el monto de un límite existente."""

    model_config = ConfigDict(extra="forbid")

    monto_limite: MontoLimite


class LimiteResponse(BaseModel):
    id: int
    categoria_id: int
    categoria: str
    anio: int
    mes: int
    monto_limite: float

    @classmethod
    def desde(cls, limite: LimiteCategoria) -> "LimiteResponse":
        return cls(
            id=limite.id,
            categoria_id=limite.categoria_id,
            categoria=limite.categoria.nombre,
            anio=limite.mes.year,
            mes=limite.mes.month,
            monto_limite=float(limite.monto_limite),
        )


class SaldoCategoriaResponse(BaseModel):
    """Gasto del mes en una categoría y, si tiene límite, su disponible (RF13)."""

    categoria_id: int
    categoria: str
    gastado: float
    limite_id: int | None = None
    limite: float | None = None
    disponible: float | None = None
    porcentaje: int | None = None
    nivel: NivelLimite | None = None


class ResumenMesResponse(BaseModel):
    """Saldo del mes: el presupuesto son los ingresos del mes (RN2)."""

    anio: int
    mes: int
    ingresos: float
    gastos: float
    disponible: float
    porcentaje_usado: int | None
    categorias: list[SaldoCategoriaResponse]
