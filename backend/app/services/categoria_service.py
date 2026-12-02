"""Reglas de negocio de Categoría (CU05 Gestionar categorías; RF7, RF8, RN4, RN6)."""

from app.exceptions.errores import RecursoNoEncontradoError, ReglaNegocioError
from app.models.categoria import Categoria, EstadoCategoria
from app.repositories.categoria_repository import CategoriaRepository
from app.schemas.categoria import CategoriaRequest, CategoriaResponse

MENSAJE_NO_ENCONTRADA = "No existe la categoría {id}"
MENSAJE_DUPLICADA = "Ya existe esa categoría"
MENSAJE_PREDEFINIDA = "Las categorías predefinidas no se pueden modificar ni eliminar"
MENSAJE_ELIMINADA = "La categoría ya fue eliminada"


class CategoriaService:
    def __init__(self, repositorio: CategoriaRepository, usuario_id: int) -> None:
        self._repo = repositorio
        self._usuario_id = usuario_id

    def listar(self, estado: EstadoCategoria | None = None) -> list[CategoriaResponse]:
        return [CategoriaResponse.desde(c) for c in self._repo.listar(self._usuario_id, estado)]

    def obtener(self, categoria_id: int) -> CategoriaResponse:
        return CategoriaResponse.desde(self._buscar(categoria_id))

    def crear(self, datos: CategoriaRequest) -> CategoriaResponse:
        self._validar_nombre_libre(datos.nombre)
        categoria = self._repo.guardar(Categoria(datos.nombre, self._usuario_id))
        self._repo.confirmar()
        return CategoriaResponse.desde(categoria)

    def renombrar(self, categoria_id: int, datos: CategoriaRequest) -> CategoriaResponse:
        categoria = self._buscar_modificable(categoria_id)
        self._validar_nombre_libre(datos.nombre, excluir_id=categoria.id)
        categoria.renombrar(datos.nombre)
        self._repo.confirmar()
        return CategoriaResponse.desde(categoria)

    def dar_de_baja(self, categoria_id: int) -> CategoriaResponse:
        categoria = self._buscar_modificable(categoria_id)
        # Baja lógica: cuando existan Movimiento y Límite mensual, sus movimientos pasarán
        # a "Otros" (RN4) y su límite se retirará (RN8).
        categoria.dar_de_baja()
        self._repo.confirmar()
        return CategoriaResponse.desde(categoria)

    def _buscar(self, categoria_id: int) -> Categoria:
        categoria = self._repo.buscar_visible(categoria_id, self._usuario_id)
        if categoria is None:
            raise RecursoNoEncontradoError(MENSAJE_NO_ENCONTRADA.format(id=categoria_id))
        return categoria

    def _buscar_modificable(self, categoria_id: int) -> Categoria:
        categoria = self._buscar(categoria_id)
        if categoria.predefinida:
            raise ReglaNegocioError(MENSAJE_PREDEFINIDA)
        if not categoria.esta_activa:
            raise ReglaNegocioError(MENSAJE_ELIMINADA)
        return categoria

    def _validar_nombre_libre(self, nombre: str, excluir_id: int | None = None) -> None:
        if self._repo.existe_nombre_activo(nombre, self._usuario_id, excluir_id):
            raise ReglaNegocioError(MENSAJE_DUPLICADA)
