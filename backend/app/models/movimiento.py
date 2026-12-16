"""Entidad Movimiento (modelo E-R: usuario_id, categoria_id, tipo, monto, fecha, fuente, origen).

Un gasto lleva categoría (RF4) y un ingreso lleva fuente (RF3). La descripción opcional del
gasto (RF4) no estaba en el modelo E-R y se agrega como columna nula.
"""

import enum
from datetime import date, datetime
from decimal import Decimal

from sqlalchemy import CheckConstraint, Date, DateTime, Enum, ForeignKey, Index, Numeric, String
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base
from app.models.categoria import Categoria
from app.models.usuario import ahora

LONGITUD_MAXIMA_FUENTE = 60
LONGITUD_MAXIMA_DESCRIPCION = 80
MONTO_MAXIMO = Decimal("10000")


class TipoMovimiento(enum.StrEnum):
    INGRESO = "INGRESO"
    GASTO = "GASTO"


class OrigenMovimiento(enum.StrEnum):
    MANUAL = "MANUAL"
    VOZ = "VOZ"


class Movimiento(Base):
    __tablename__ = "movimientos"
    __table_args__ = (
        CheckConstraint(
            "(tipo = 'GASTO' AND categoria_id IS NOT NULL AND fuente IS NULL) OR "
            "(tipo = 'INGRESO' AND categoria_id IS NULL AND fuente IS NOT NULL)",
            name="ck_movimiento_tipo",
        ),
        # RN1: mayor que 0 y máximo 10 000.
        CheckConstraint("monto > 0 AND monto <= 10000", name="ck_movimiento_monto"),
        Index("ix_movimientos_usuario_fecha", "usuario_id", "fecha"),
    )

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    usuario_id: Mapped[int] = mapped_column(ForeignKey("usuarios.id"))
    categoria_id: Mapped[int | None] = mapped_column(ForeignKey("categorias.id"), index=True)
    tipo: Mapped[TipoMovimiento] = mapped_column(
        Enum(TipoMovimiento, native_enum=False, length=10, validate_strings=True)
    )
    monto: Mapped[Decimal] = mapped_column(Numeric(7, 2))
    fecha: Mapped[date] = mapped_column(Date)
    fuente: Mapped[str | None] = mapped_column(String(LONGITUD_MAXIMA_FUENTE))
    descripcion: Mapped[str | None] = mapped_column(String(LONGITUD_MAXIMA_DESCRIPCION))
    origen: Mapped[OrigenMovimiento] = mapped_column(
        Enum(OrigenMovimiento, native_enum=False, length=10, validate_strings=True),
        default=OrigenMovimiento.MANUAL,
    )
    creado_en: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=ahora)

    categoria: Mapped[Categoria | None] = relationship(lazy="joined")

    @property
    def es_gasto(self) -> bool:
        return self.tipo == TipoMovimiento.GASTO
