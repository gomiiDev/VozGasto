"""Pruebas unitarias del servicio: reglas de negocio sin API ni base de datos real."""

import pytest

from app.exceptions.errores import RecursoNoEncontradoError, ReglaNegocioError
from app.models.categoria import Categoria, EstadoCategoria
from app.schemas.categoria import CategoriaRequest
from app.services.categoria_service import CategoriaService

USUARIO = 1
OTRO_USUARIO = 2


class RepositorioFalso:
    """Doble de prueba en memoria con la misma interfaz que CategoriaRepository."""

    def __init__(self, categorias: list[Categoria]) -> None:
        self.categorias = categorias
        for indice, categoria in enumerate(categorias, start=1):
            categoria.id = indice
        self.confirmaciones = 0

    def _visible(self, c: Categoria, usuario_id: int) -> bool:
        return c.predefinida or c.usuario_id == usuario_id

    def listar(self, usuario_id, estado=None):
        return [
            c
            for c in self.categorias
            if self._visible(c, usuario_id) and (estado is None or c.estado == estado)
        ]

    def buscar_visible(self, categoria_id, usuario_id):
        return next(
            (c for c in self.categorias if c.id == categoria_id and self._visible(c, usuario_id)),
            None,
        )

    def existe_nombre_activo(self, nombre, usuario_id, excluir_id=None):
        return any(
            Categoria.clave(c.nombre) == Categoria.clave(nombre)
            and c.esta_activa
            and self._visible(c, usuario_id)
            and c.id != excluir_id
            for c in self.categorias
        )

    def guardar(self, categoria):
        categoria.id = len(self.categorias) + 1
        self.categorias.append(categoria)
        return categoria

    def confirmar(self):
        self.confirmaciones += 1


@pytest.fixture
def repo() -> RepositorioFalso:
    return RepositorioFalso(
        [
            Categoria("Alimentación", usuario_id=None, predefinida=True),
            Categoria("Mascotas", usuario_id=USUARIO),
            Categoria("Secreta", usuario_id=OTRO_USUARIO),
        ]
    )


@pytest.fixture
def servicio(repo) -> CategoriaService:
    return CategoriaService(repo, USUARIO)


def test_no_lista_categorias_de_otro_usuario(servicio):
    nombres = [c.nombre for c in servicio.listar()]

    assert nombres == ["Alimentación", "Mascotas"]


def test_categoria_de_otro_usuario_se_trata_como_inexistente(servicio):
    with pytest.raises(RecursoNoEncontradoError):
        servicio.obtener(3)


def test_crear_confirma_la_transaccion(servicio, repo):
    creada = servicio.crear(CategoriaRequest(nombre="Viajes"))

    assert creada.estado == EstadoCategoria.ACTIVA
    assert repo.confirmaciones == 1


def test_nombre_de_otro_usuario_no_cuenta_como_duplicado(servicio):
    assert servicio.crear(CategoriaRequest(nombre="Secreta")).nombre == "Secreta"


def test_duplicado_no_confirma_nada(servicio, repo):
    with pytest.raises(ReglaNegocioError):
        servicio.crear(CategoriaRequest(nombre="mascotas"))

    assert repo.confirmaciones == 0


def test_no_se_elimina_una_predefinida(servicio):
    with pytest.raises(ReglaNegocioError):
        servicio.dar_de_baja(1)


def test_no_se_renombra_una_eliminada(servicio):
    servicio.dar_de_baja(2)

    with pytest.raises(ReglaNegocioError):
        servicio.renombrar(2, CategoriaRequest(nombre="Animales"))
