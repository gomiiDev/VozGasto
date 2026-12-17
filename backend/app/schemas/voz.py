"""DTO de la interpretación de una frase dictada (CU11)."""

from datetime import date
from typing import Annotated, Self

from pydantic import BaseModel, ConfigDict, Field, StringConstraints

from app.models.movimiento import TipoMovimiento
from app.nlp.extractor import MENSAJES, CodigoAviso, Interpretacion

LONGITUD_MAXIMA_FRASE = 200


class FraseRequest(BaseModel):
    """Texto reconocido por el celular. El audio nunca llega al servidor."""

    model_config = ConfigDict(
        extra="forbid",
        json_schema_extra={
            "examples": [{"texto": "gasté 12 dólares en comida", "fecha_local": "2026-12-16"}]
        },
    )

    texto: Annotated[
        str,
        StringConstraints(strip_whitespace=True, min_length=2, max_length=LONGITUD_MAXIMA_FRASE),
    ]
    fecha_local: date = Field(
        description="Fecha de hoy en el teléfono. El servidor usa UTC y en Ecuador, desde las "
        "19:00, ya estaría en el día siguiente."
    )


class AvisoResponse(BaseModel):
    codigo: CodigoAviso
    mensaje: str


class PropuestaResponse(BaseModel):
    """Propuesta para confirmar o corregir (RN3). Interpretar no guarda nada."""

    texto: str
    tipo: TipoMovimiento
    monto: float | None
    fecha: date
    categoria_id: int | None
    categoria: str | None
    fuente: str | None
    descripcion: str | None
    avisos: list[AvisoResponse]

    @classmethod
    def desde(cls, texto: str, leido: Interpretacion) -> Self:
        return cls(
            texto=texto,
            tipo=leido.tipo,
            monto=None if leido.monto is None else float(leido.monto),
            fecha=leido.fecha,
            categoria_id=leido.categoria.id if leido.categoria else None,
            categoria=leido.categoria.nombre if leido.categoria else None,
            fuente=leido.fuente,
            descripcion=leido.descripcion,
            avisos=[AvisoResponse(codigo=a, mensaje=MENSAJES[a]) for a in leido.avisos],
        )
