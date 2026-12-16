"""Pruebas de la entidad Categoría, su repositorio y sus DTO."""

import pytest
from pydantic import ValidationError

from app.models.categoria import Categoria, EstadoCategoria
from app.repositories.categoria_repository import CategoriaRepository
from app.schemas.categoria import CategoriaRequest, CategoriaResponse

USUARIO = 1
OTRO_USUARIO = 2


@pytest.fixture
def repo(sesion) -> CategoriaRepository:
    repositorio = CategoriaRepository(sesion)
    repositorio.guardar(Categoria("Alimentación", usuario_id=None, predefinida=True))
    repositorio.guardar(Categoria("Mascotas", usuario_id=USUARIO))
    repositorio.guardar(Categoria("Secreta", usuario_id=OTRO_USUARIO))
    repositorio.confirmar()
    return repositorio


@pytest.mark.parametrize("nombre", ["ALIMENTACIÓN", "alimentacion", "  Alimentación  "])
def test_clave_ignora_tildes_mayusculas_y_espacios(nombre):
    assert Categoria.clave(nombre) == "alimentacion"


def test_nueva_categoria_nace_activa():
    categoria = Categoria("Viajes", usuario_id=USUARIO)

    assert categoria.estado == EstadoCategoria.ACTIVA
    assert categoria.esta_activa


def test_dar_de_baja_cambia_el_estado():
    categoria = Categoria("Viajes", usuario_id=USUARIO)

    categoria.dar_de_baja()

    assert categoria.estado == EstadoCategoria.ELIMINADA


def test_listar_solo_devuelve_predefinidas_y_propias(repo):
    nombres = [c.nombre for c in repo.listar(USUARIO)]

    assert nombres == ["Alimentación", "Mascotas"]


def test_listar_filtra_por_estado(repo):
    mascotas = repo.listar(USUARIO)[1]
    mascotas.dar_de_baja()
    repo.confirmar()

    assert [c.nombre for c in repo.listar(USUARIO, EstadoCategoria.ELIMINADA)] == ["Mascotas"]
    assert [c.nombre for c in repo.listar(USUARIO, EstadoCategoria.ACTIVA)] == ["Alimentación"]


def test_buscar_visible_no_encuentra_categorias_de_otro_usuario(repo):
    secreta_id = 3

    assert repo.buscar_visible(secreta_id, USUARIO) is None
    assert repo.buscar_visible(secreta_id, OTRO_USUARIO).nombre == "Secreta"


@pytest.mark.parametrize(
    ("nombre", "esperado"),
    [("alimentacion", True), ("MASCOTAS", True), ("Secreta", False), ("Viajes", False)],
)
def test_existe_nombre_activo(repo, nombre, esperado):
    assert repo.existe_nombre_activo(nombre, USUARIO) is esperado


def test_existe_nombre_activo_puede_excluir_la_propia_categoria(repo):
    mascotas_id = 2

    assert repo.existe_nombre_activo("Mascotas", USUARIO, excluir_id=mascotas_id) is False


def test_existe_predefinida(repo):
    assert repo.existe_predefinida("Alimentación") is True
    assert repo.existe_predefinida("Mascotas") is False


def test_request_limpia_espacios_y_rechaza_campos_extra():
    assert CategoriaRequest(nombre="  Viajes  ").nombre == "Viajes"
    with pytest.raises(ValidationError):
        CategoriaRequest(nombre="Viajes", usuario_id=OTRO_USUARIO)


@pytest.mark.parametrize("nombre", ["", "A", "x" * 41, "Viajes1", "Dos  espacios", "<b>"])
def test_request_rechaza_nombres_invalidos(nombre):
    with pytest.raises(ValidationError):
        CategoriaRequest(nombre=nombre)


def test_response_no_expone_el_usuario(repo):
    respuesta = CategoriaResponse.desde(repo.listar(USUARIO)[1])

    assert respuesta.model_dump() == {
        "id": 2,
        "nombre": "Mascotas",
        "predefinida": False,
        "estado": EstadoCategoria.ACTIVA,
    }
