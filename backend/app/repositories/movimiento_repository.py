"""Acceso a datos de Movimiento. No contiene reglas de negocio."""

from datetime import date
from decimal import Decimal

from sqlalchemy import func, select, update
from sqlalchemy.orm import Session

from app.models.movimiento import Movimiento, TipoMovimiento


class MovimientoRepository:
    def __init__(self, sesion: Session) -> None:
        self._sesion = sesion

    def listar(
        self,
        usuario_id: int,
        desde: date,
        hasta: date,
        tipo: TipoMovimiento | None = None,
        categoria_id: int | None = None,
    ) -> list[Movimiento]:
        # Siempre filtra por usuario: nadie ve movimientos ajenos (RN6).
        consulta = select(Movimiento).where(
            Movimiento.usuario_id == usuario_id,
            Movimiento.fecha >= desde,
            Movimiento.fecha <= hasta,
        )
        if tipo is not None:
            consulta = consulta.where(Movimiento.tipo == tipo)
        if categoria_id is not None:
            consulta = consulta.where(Movimiento.categoria_id == categoria_id)
        consulta = consulta.order_by(Movimiento.fecha.desc(), Movimiento.id.desc())
        return list(self._sesion.scalars(consulta).unique())

    def buscar(self, movimiento_id: int, usuario_id: int) -> Movimiento | None:
        consulta = select(Movimiento).where(
            Movimiento.id == movimiento_id, Movimiento.usuario_id == usuario_id
        )
        return self._sesion.scalars(consulta).unique().first()

    def totales_por_tipo(
        self, usuario_id: int, desde: date, hasta: date
    ) -> dict[TipoMovimiento, Decimal]:
        consulta = (
            select(Movimiento.tipo, func.sum(Movimiento.monto))
            .where(
                Movimiento.usuario_id == usuario_id,
                Movimiento.fecha >= desde,
                Movimiento.fecha <= hasta,
            )
            .group_by(Movimiento.tipo)
        )
        return {tipo: Decimal(total) for tipo, total in self._sesion.execute(consulta)}

    def gastos_por_categoria(self, usuario_id: int, desde: date, hasta: date) -> dict[int, Decimal]:
        consulta = (
            select(Movimiento.categoria_id, func.sum(Movimiento.monto))
            .where(
                Movimiento.usuario_id == usuario_id,
                Movimiento.tipo == TipoMovimiento.GASTO,
                Movimiento.fecha >= desde,
                Movimiento.fecha <= hasta,
            )
            .group_by(Movimiento.categoria_id)
        )
        return {
            categoria_id: Decimal(total) for categoria_id, total in self._sesion.execute(consulta)
        }

    def reasignar_categoria(self, origen_id: int, destino_id: int) -> None:
        self._sesion.execute(
            update(Movimiento)
            .where(Movimiento.categoria_id == origen_id)
            .values(categoria_id=destino_id)
        )

    def guardar(self, movimiento: Movimiento) -> Movimiento:
        self._sesion.add(movimiento)
        self._sesion.flush()
        return movimiento

    def eliminar(self, movimiento: Movimiento) -> None:
        self._sesion.delete(movimiento)
        self._sesion.flush()

    def confirmar(self) -> None:
        self._sesion.commit()
