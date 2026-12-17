"""Servicio de voz: qué categorías usa y cómo valida la fecha del teléfono."""

from datetime import UTC, datetime, timedelta

import pytest

from app.exceptions.errores import ReglaNegocioError
from app.models.categoria import Categoria, EstadoCategoria
from app.schemas.voz import FraseRequest
from app.services.voz_service import VozService

HOY_UTC = datetime.now(UTC).date()


class RepositorioFalso:
    def __init__(self, categorias):
        self._categorias = categorias
        self.consulta = None

    def listar(self, usuario_id, estado=None):
        self.consulta = (usuario_id, estado)
        return self._categorias


def interpretar(texto="gasté 5 en comida", fecha_local=HOY_UTC, repositorio=None):
    servicio = VozService(repositorio or RepositorioFalso([]), usuario_id=7)
    return servicio.interpretar(FraseRequest(texto=texto, fecha_local=fecha_local))


def test_solo_pide_las_categorias_activas_del_usuario():
    repositorio = RepositorioFalso([])
    interpretar(repositorio=repositorio)
    assert repositorio.consulta == (7, EstadoCategoria.ACTIVA)


def test_propone_el_id_de_la_categoria():
    categoria = Categoria("Alimentación", None, predefinida=True)
    categoria.id = 1
    propuesta = interpretar(repositorio=RepositorioFalso([categoria]))
    assert (propuesta.categoria_id, propuesta.categoria) == (1, "Alimentación")


@pytest.mark.parametrize("dias", [-1, 0, 1])
def test_ayer_se_calcula_con_la_fecha_del_telefono(dias):
    local = HOY_UTC + timedelta(days=dias)
    assert interpretar("ayer gasté 5", local).fecha == local - timedelta(days=1)


@pytest.mark.parametrize("dias", [-2, 2])
def test_rechaza_una_fecha_del_telefono_imposible(dias):
    with pytest.raises(ReglaNegocioError):
        interpretar(fecha_local=HOY_UTC + timedelta(days=dias))
