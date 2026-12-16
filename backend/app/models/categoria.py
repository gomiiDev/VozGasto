"""Entidad Categoría (modelo E-R: id_categoria, id_usuario, nombre, predefinida)."""

import enum
import unicodedata

from sqlalchemy import CheckConstraint, Enum, ForeignKey, String
from sqlalchemy.orm import Mapped, mapped_column

from app.core.database import Base

LONGITUD_MAXIMA_NOMBRE = 40


class EstadoCategoria(enum.StrEnum):
    ACTIVA = "ACTIVA"
    ELIMINADA = "ELIMINADA"


class Categoria(Base):
    __tablename__ = "categorias"
    __table_args__ = (
        CheckConstraint(
            "(predefinida AND usuario_id IS NULL) OR (NOT predefinida AND usuario_id IS NOT NULL)",
            name="ck_categoria_propietario",
        ),
    )

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    nombre: Mapped[str] = mapped_column(String(LONGITUD_MAXIMA_NOMBRE))
    predefinida: Mapped[bool] = mapped_column(default=False)
    usuario_id: Mapped[int | None] = mapped_column(ForeignKey("usuarios.id"), index=True)
    estado: Mapped[EstadoCategoria] = mapped_column(
        Enum(EstadoCategoria, native_enum=False, length=20, validate_strings=True),
        default=EstadoCategoria.ACTIVA,
    )

    def __init__(self, nombre: str, usuario_id: int | None, predefinida: bool = False) -> None:
        self.nombre = nombre
        self.usuario_id = usuario_id
        self.predefinida = predefinida
        self.estado = EstadoCategoria.ACTIVA

    @staticmethod
    def clave(nombre: str) -> str:
        """Forma comparable de un nombre: sin tildes, sin mayúsculas y sin espacios extra.

        Se calcula en Python y no en SQL porque lower() de SQLite solo convierte ASCII:
        así «ALIMENTACIÓN», «alimentacion» y «Alimentación» son iguales en todos los entornos.
        """
        sin_tildes = unicodedata.normalize("NFKD", nombre).encode("ascii", "ignore").decode()
        return " ".join(sin_tildes.casefold().split())

    @property
    def esta_activa(self) -> bool:
        return self.estado == EstadoCategoria.ACTIVA

    def renombrar(self, nombre: str) -> None:
        self.nombre = nombre

    def dar_de_baja(self) -> None:
        self.estado = EstadoCategoria.ELIMINADA
