"""Entidad Límite por categoría (modelo E-R: usuario_id, categoria_id, mes, monto_limite).

El presupuesto del mes no se guarda: es la suma de los ingresos del mes (RN2). Lo que la
persona define es el límite de cada categoría en un mes (RF12, CU13).
"""

from datetime import date
from decimal import Decimal

from sqlalchemy import CheckConstraint, Date, ForeignKey, Numeric, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base
from app.models.categoria import Categoria


class LimiteCategoria(Base):
    __tablename__ = "limites_categoria"
    __table_args__ = (
        UniqueConstraint("usuario_id", "categoria_id", "mes", name="uq_limite_categoria_mes"),
        CheckConstraint("monto_limite > 0", name="ck_limite_positivo"),
    )

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    usuario_id: Mapped[int] = mapped_column(ForeignKey("usuarios.id"), index=True)
    categoria_id: Mapped[int] = mapped_column(ForeignKey("categorias.id"))
    # Primer día del mes al que aplica.
    mes: Mapped[date] = mapped_column(Date)
    monto_limite: Mapped[Decimal] = mapped_column(Numeric(7, 2))

    categoria: Mapped[Categoria] = relationship(lazy="joined")
