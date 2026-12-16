"""Reglas de presupuesto (CU13, CU14, CU15; RF12 a RF14; RN2, RN6, RN7)."""

from decimal import ROUND_HALF_UP, Decimal

from app.core.periodo import inicio_de_mes, rango_de_mes
from app.exceptions.errores import RecursoNoEncontradoError, ReglaNegocioError
from app.models.limite import LimiteCategoria
from app.models.movimiento import TipoMovimiento
from app.repositories.categoria_repository import CategoriaRepository
from app.repositories.limite_repository import LimiteRepository
from app.repositories.movimiento_repository import MovimientoRepository
from app.schemas.presupuesto import (
    LimiteCambioRequest,
    LimiteRequest,
    LimiteResponse,
    NivelLimite,
    ResumenMesResponse,
    SaldoCategoriaResponse,
)
from app.services.categoria_service import MENSAJE_ELIMINADA, MENSAJE_NO_ENCONTRADA

MENSAJE_LIMITE_NO_ENCONTRADO = "No existe el límite {id}"
MENSAJE_LIMITE_DUPLICADO = "Esa categoría ya tiene un límite en ese mes"
UMBRAL_ALERTA = Decimal("0.8")
CERO = Decimal("0")


def nivel_de(gastado: Decimal, limite: Decimal) -> NivelLimite:
    """RF14: alerta al llegar al 80 % y excedido al superar el límite."""
    if gastado > limite:
        return NivelLimite.EXCEDIDO
    if gastado >= limite * UMBRAL_ALERTA:
        return NivelLimite.ALERTA
    return NivelLimite.NORMAL


def porcentaje(parte: Decimal, total: Decimal) -> int | None:
    if total <= 0:
        return None
    return int((parte * 100 / total).quantize(Decimal("1"), rounding=ROUND_HALF_UP))


class PresupuestoService:
    def __init__(
        self,
        movimientos: MovimientoRepository,
        limites: LimiteRepository,
        categorias: CategoriaRepository,
        usuario_id: int,
    ) -> None:
        self._movimientos = movimientos
        self._limites = limites
        self._categorias = categorias
        self._usuario_id = usuario_id

    def resumen(self, anio: int, mes: int) -> ResumenMesResponse:
        desde, hasta = rango_de_mes(anio, mes)
        totales = self._movimientos.totales_por_tipo(self._usuario_id, desde, hasta)
        # RN2: el presupuesto del mes son sus ingresos; el sobrante no se traslada.
        ingresos = totales.get(TipoMovimiento.INGRESO, CERO)
        gastos = totales.get(TipoMovimiento.GASTO, CERO)
        gastado_por_categoria = self._movimientos.gastos_por_categoria(
            self._usuario_id, desde, hasta
        )
        limites = {
            limite.categoria_id: limite for limite in self._limites.listar(self._usuario_id, desde)
        }
        nombres = {c.id: c.nombre for c in self._categorias.listar(self._usuario_id)}
        categorias = [
            self._saldo_categoria(
                categoria_id,
                nombres.get(categoria_id, ""),
                gastado_por_categoria.get(categoria_id, CERO),
                limites.get(categoria_id),
            )
            for categoria_id in sorted(set(gastado_por_categoria) | set(limites))
        ]
        categorias.sort(key=lambda c: (c.porcentaje is None, -(c.porcentaje or 0), -c.gastado))
        return ResumenMesResponse(
            anio=anio,
            mes=mes,
            ingresos=float(ingresos),
            gastos=float(gastos),
            # RN7: un gasto real se registra aunque deje saldo negativo.
            disponible=float(ingresos - gastos),
            porcentaje_usado=porcentaje(gastos, ingresos),
            categorias=categorias,
        )

    def listar_limites(self, anio: int, mes: int) -> list[LimiteResponse]:
        mes_inicio = inicio_de_mes(anio, mes)
        limites = self._limites.listar(self._usuario_id, mes_inicio)
        return [LimiteResponse.desde(limite) for limite in limites]

    def crear_limite(self, datos: LimiteRequest) -> LimiteResponse:
        categoria = self._categorias.buscar_visible(datos.categoria_id, self._usuario_id)
        if categoria is None:
            raise RecursoNoEncontradoError(MENSAJE_NO_ENCONTRADA.format(id=datos.categoria_id))
        if not categoria.esta_activa:
            raise ReglaNegocioError(MENSAJE_ELIMINADA)
        mes_inicio = inicio_de_mes(datos.anio, datos.mes)
        if self._limites.existe(self._usuario_id, categoria.id, mes_inicio):
            raise ReglaNegocioError(MENSAJE_LIMITE_DUPLICADO)
        limite = LimiteCategoria(
            usuario_id=self._usuario_id,
            categoria_id=categoria.id,
            mes=mes_inicio,
            monto_limite=datos.monto_limite,
        )
        self._limites.guardar(limite)
        self._limites.confirmar()
        return LimiteResponse.desde(self._buscar_limite(limite.id))

    def cambiar_limite(self, limite_id: int, datos: LimiteCambioRequest) -> LimiteResponse:
        limite = self._buscar_limite(limite_id)
        limite.monto_limite = datos.monto_limite
        self._limites.confirmar()
        return LimiteResponse.desde(limite)

    def eliminar_limite(self, limite_id: int) -> None:
        self._limites.eliminar(self._buscar_limite(limite_id))
        self._limites.confirmar()

    def _buscar_limite(self, limite_id: int) -> LimiteCategoria:
        limite = self._limites.buscar(limite_id, self._usuario_id)
        if limite is None:
            raise RecursoNoEncontradoError(MENSAJE_LIMITE_NO_ENCONTRADO.format(id=limite_id))
        return limite

    @staticmethod
    def _saldo_categoria(
        categoria_id: int,
        nombre: str,
        gastado: Decimal,
        limite: LimiteCategoria | None,
    ) -> SaldoCategoriaResponse:
        saldo = SaldoCategoriaResponse(
            categoria_id=categoria_id, categoria=nombre, gastado=float(gastado)
        )
        if limite is not None:
            saldo.limite_id = limite.id
            saldo.limite = float(limite.monto_limite)
            saldo.disponible = float(limite.monto_limite - gastado)
            saldo.porcentaje = porcentaje(gastado, limite.monto_limite)
            saldo.nivel = nivel_de(gastado, limite.monto_limite)
        return saldo
