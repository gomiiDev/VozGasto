"""Pruebas de la carga de datos al arrancar."""

from app.core.datos_iniciales import (
    CATEGORIAS_EJEMPLO,
    CATEGORIAS_PREDEFINIDAS,
    cargar_datos_ejemplo,
    cargar_predefinidas,
)
from app.repositories.categoria_repository import CategoriaRepository

USUARIO = 1


def test_carga_las_ocho_predefinidas(sesion):
    cargar_predefinidas(sesion)

    categorias = CategoriaRepository(sesion).listar(USUARIO)
    assert [c.nombre for c in categorias] == list(CATEGORIAS_PREDEFINIDAS)
    assert all(c.predefinida and c.usuario_id is None for c in categorias)


def test_cargar_predefinidas_dos_veces_no_las_duplica(sesion):
    cargar_predefinidas(sesion)
    cargar_predefinidas(sesion)

    assert len(CategoriaRepository(sesion).listar(USUARIO)) == len(CATEGORIAS_PREDEFINIDAS)


def test_datos_de_ejemplo_son_del_usuario_demo_e_idempotentes(sesion):
    cargar_predefinidas(sesion)
    cargar_datos_ejemplo(sesion, USUARIO)
    cargar_datos_ejemplo(sesion, USUARIO)

    propias = [c for c in CategoriaRepository(sesion).listar(USUARIO) if not c.predefinida]
    assert [c.nombre for c in propias] == list(CATEGORIAS_EJEMPLO)
    assert all(c.usuario_id == USUARIO for c in propias)
