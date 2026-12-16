"""Acceso a datos de Límite por categoría. No contiene reglas de negocio."""

from datetime import date

from sqlalchemy import delete, select
from sqlalchemy.orm import Session

from app.models.limite import LimiteCategoria


class LimiteRepository:
    def __init__(self, sesion: Session) -> None:
        self._sesion = sesion

    def listar(self, usuario_id: int, mes: date) -> list[LimiteCategoria]:
        consulta = (
            select(LimiteCategoria)
            .where(LimiteCategoria.usuario_id == usuario_id, LimiteCategoria.mes == mes)
            .order_by(LimiteCategoria.categoria_id)
        )
        return list(self._sesion.scalars(consulta).unique())

    def buscar(self, limite_id: int, usuario_id: int) -> LimiteCategoria | None:
        consulta = select(LimiteCategoria).where(
            LimiteCategoria.id == limite_id, LimiteCategoria.usuario_id == usuario_id
        )
        return self._sesion.scalars(consulta).unique().first()

    def existe(self, usuario_id: int, categoria_id: int, mes: date) -> bool:
        consulta = select(LimiteCategoria.id).where(
            LimiteCategoria.usuario_id == usuario_id,
            LimiteCategoria.categoria_id == categoria_id,
            LimiteCategoria.mes == mes,
        )
        return self._sesion.scalars(consulta.limit(1)).first() is not None

    def retirar_de_categoria(self, categoria_id: int) -> None:
        self._sesion.execute(
            delete(LimiteCategoria).where(LimiteCategoria.categoria_id == categoria_id)
        )

    def guardar(self, limite: LimiteCategoria) -> LimiteCategoria:
        self._sesion.add(limite)
        self._sesion.flush()
        return limite

    def eliminar(self, limite: LimiteCategoria) -> None:
        self._sesion.delete(limite)
        self._sesion.flush()

    def confirmar(self) -> None:
        self._sesion.commit()
