"""Reglas de negocio de Movimiento (CU06 a CU09, CU18; RF3 a RF6, RF16; RN1, RN6)."""

from app.core.periodo import rango_de_mes
from app.exceptions.errores import RecursoNoEncontradoError, ReglaNegocioError
from app.models.categoria import Categoria
from app.models.movimiento import Movimiento, TipoMovimiento
from app.repositories.categoria_repository import CategoriaRepository
from app.repositories.movimiento_repository import MovimientoRepository
from app.schemas.movimiento import MovimientoRequest, MovimientoResponse
from app.services.categoria_service import MENSAJE_ELIMINADA, MENSAJE_NO_ENCONTRADA

MENSAJE_MOVIMIENTO_NO_ENCONTRADO = "No existe el movimiento {id}"


class MovimientoService:
    def __init__(
        self,
        movimientos: MovimientoRepository,
        categorias: CategoriaRepository,
        usuario_id: int,
    ) -> None:
        self._movimientos = movimientos
        self._categorias = categorias
        self._usuario_id = usuario_id

    def listar(
        self,
        anio: int,
        mes: int,
        tipo: TipoMovimiento | None = None,
        categoria_id: int | None = None,
    ) -> list[MovimientoResponse]:
        desde, hasta = rango_de_mes(anio, mes)
        return [
            MovimientoResponse.desde(m)
            for m in self._movimientos.listar(self._usuario_id, desde, hasta, tipo, categoria_id)
        ]

    def obtener(self, movimiento_id: int) -> MovimientoResponse:
        return MovimientoResponse.desde(self._buscar(movimiento_id))

    def crear(self, datos: MovimientoRequest) -> MovimientoResponse:
        categoria = self._validar_categoria(datos)
        movimiento = Movimiento(usuario_id=self._usuario_id)
        self._aplicar(movimiento, datos, categoria)
        self._movimientos.guardar(movimiento)
        self._movimientos.confirmar()
        return MovimientoResponse.desde(self._buscar(movimiento.id))

    def actualizar(self, movimiento_id: int, datos: MovimientoRequest) -> MovimientoResponse:
        movimiento = self._buscar(movimiento_id)
        categoria = self._validar_categoria(datos, actual=movimiento)
        self._aplicar(movimiento, datos, categoria)
        self._movimientos.guardar(movimiento)
        self._movimientos.confirmar()
        return MovimientoResponse.desde(self._buscar(movimiento.id))

    def eliminar(self, movimiento_id: int) -> None:
        movimiento = self._buscar(movimiento_id)
        self._movimientos.eliminar(movimiento)
        self._movimientos.confirmar()

    def _buscar(self, movimiento_id: int) -> Movimiento:
        movimiento = self._movimientos.buscar(movimiento_id, self._usuario_id)
        if movimiento is None:
            raise RecursoNoEncontradoError(
                MENSAJE_MOVIMIENTO_NO_ENCONTRADO.format(id=movimiento_id)
            )
        return movimiento

    def _validar_categoria(
        self, datos: MovimientoRequest, actual: Movimiento | None = None
    ) -> Categoria | None:
        if datos.categoria_id is None:
            return None
        categoria = self._categorias.buscar_visible(datos.categoria_id, self._usuario_id)
        if categoria is None:
            raise RecursoNoEncontradoError(MENSAJE_NO_ENCONTRADA.format(id=datos.categoria_id))
        # Un gasto que ya estaba en la categoría puede editarse, pero no se puede mover
        # un gasto nuevo a una categoría dada de baja.
        sin_cambio = actual is not None and actual.categoria_id == categoria.id
        if not categoria.esta_activa and not sin_cambio:
            raise ReglaNegocioError(MENSAJE_ELIMINADA)
        return categoria

    @staticmethod
    def _aplicar(
        movimiento: Movimiento, datos: MovimientoRequest, categoria: Categoria | None
    ) -> None:
        movimiento.tipo = datos.tipo
        movimiento.monto = datos.monto
        movimiento.fecha = datos.fecha
        # Se asigna la relación (no solo el id) para que la respuesta traiga el nombre nuevo.
        movimiento.categoria = categoria
        movimiento.fuente = datos.fuente
        movimiento.descripcion = datos.descripcion
        movimiento.origen = datos.origen
