"""Interpretación de frases dictadas (RF10; HU8, HU9; CU10 4a, 4c y 4d; RN1; D3)."""

from datetime import date, timedelta
from decimal import Decimal

import pytest

from app.core.datos_iniciales import CATEGORIAS_PREDEFINIDAS
from app.models.categoria import Categoria
from app.models.movimiento import TipoMovimiento
from app.nlp.extractor import MENSAJES, CodigoAviso, interpretar

HOY = date(2026, 12, 1)
AYER = HOY - timedelta(days=1)
PREDEFINIDAS = [Categoria(n, None, predefinida=True) for n in CATEGORIAS_PREDEFINIDAS]


def leer(texto, *propias):
    return interpretar(texto, [*PREDEFINIDAS, *(Categoria(n, 1) for n in propias)], HOY)


def test_gasto_completo():
    leido = leer("gasté 12 dólares en comida")
    assert leido.tipo == TipoMovimiento.GASTO
    assert leido.monto == Decimal(12)
    assert leido.categoria.nombre == "Alimentación"
    assert leido.fecha == HOY
    assert leido.descripcion == "Comida"
    assert leido.fuente is None
    assert leido.avisos == ()


def test_ayer_puede_ser_del_mes_anterior():
    assert leer("ayer pagué un dólar cincuenta de bus").fecha == AYER == date(2026, 11, 30)


def test_ingreso_con_fuente():
    leido = leer("me pagaron 800 de salario")
    assert leido.tipo == TipoMovimiento.INGRESO
    assert (leido.monto, leido.fuente) == (Decimal(800), "Salario")
    assert leido.categoria is None
    assert leido.descripcion is None


@pytest.mark.parametrize(
    ("frase", "tipo"),
    [
        ("cobré 500", "INGRESO"),
        ("me cobraron 4 dólares", "GASTO"),
        ("gasté 20 de lo que me pagaron", "GASTO"),
        ("sueldo 450", "INGRESO"),
        ("pagué el sueldo de la empleada 450", "GASTO"),
        ("me pagó 30 por la tarea", "INGRESO"),
        ("20 dólares de gasolina", "GASTO"),
    ],
)
def test_tipo(frase, tipo):
    assert leer(frase).tipo == tipo


@pytest.mark.parametrize(
    ("frase", "fuente"),
    [
        ("recibí 450 de mi sueldo", "Sueldo"),
        ("cobré mi sueldo de 500", "Sueldo"),
        ("me pagaron 20 por un trabajo extra", "Trabajo extra"),
        ("recibí de mi mamá 20 dólares", "Mamá"),
    ],
)
def test_fuente(frase, fuente):
    assert leer(frase).fuente == fuente


@pytest.mark.parametrize(
    ("frase", "categoria"),
    [
        ("gasté 6 en entretenimiento", "Entretenimiento"),
        ("pagué 3 dólares en dos buses", "Transporte"),
        ("pagué 25 del plan de celular", "Servicios"),
        ("gasté 8 en la farmacia", "Salud"),
        ("pagué 300 de arriendo", "Vivienda"),
        ("gasté 5 en copias", "Educación"),
        ("almorcé por 3 dólares", "Alimentación"),
        ("gasté 10", "Otros"),
        ("gasté 10 en un regalo", "Otros"),
    ],
)
def test_categoria(frase, categoria):
    assert leer(frase).categoria.nombre == categoria


def test_la_categoria_propia_gana_a_la_predefinida():
    frase = "pagué 30 dólares de comida para mis mascotas"
    assert leer(frase).categoria.nombre == "Alimentación"
    assert leer(frase, "Mascotas").categoria.nombre == "Mascotas"


def test_gana_el_nombre_propio_mas_largo():
    leido = leer("gasté 5 en comida rapida", "Comida", "Comida rápida")
    assert leido.categoria.nombre == "Comida rápida"


def test_no_repite_la_categoria_en_la_descripcion():
    assert leer("gasté 6 en entretenimiento").descripcion is None


def test_sin_categorias_no_propone_ninguna():
    assert interpretar("gasté 6 en comida", [], HOY).categoria is None


def test_descripcion_respeta_el_maximo():
    assert len(leer("gasté 5 en " + "palabra " * 20).descripcion) <= 80


def test_sin_monto():
    leido = leer("compré comida")
    assert leido.monto is None
    assert leido.avisos == (CodigoAviso.SIN_MONTO,)
    assert MENSAJES[CodigoAviso.SIN_MONTO] == "No entendí el monto"


@pytest.mark.parametrize(
    "frase", ["gasté 10.001 dólares", "gasté 0 dólares", "gasté 1,2345 dólares"]
)
def test_monto_que_incumple_rn1(frase):
    assert leer(frase).avisos == (CodigoAviso.MONTO_INVALIDO,)


def test_monto_maximo_permitido():
    assert leer("pagué diez mil dólares").avisos == ()


def test_ingreso_sin_fuente():
    leido = leer("me pagaron 100")
    assert leido.fuente is None
    assert leido.avisos == (CodigoAviso.SIN_FUENTE,)


@pytest.mark.parametrize(
    "frase",
    [
        "el lunes gasté 5 en bus",
        "anteayer gasté 5 en bus",
        "antes de ayer gasté 5 en bus",
        "mañana gasto 5 en bus",
        "hace 2 días gasté 5 en bus",
        "el 15 de noviembre gasté 5 en bus",
        "la semana pasada gasté 5 en bus",
        "el mes pasado gasté 5 en bus",
    ],
)
def test_fecha_que_no_se_interpreta(frase):
    leido = leer(frase)
    assert leido.avisos == (CodigoAviso.FECHA_NO_ADMITIDA,)
    assert leido.fecha == HOY
    assert leido.monto == Decimal(5)


@pytest.mark.parametrize(
    ("frase", "fecha"),
    [
        ("hoy gasté 5 en bus", HOY),
        ("esta mañana gasté 5 en bus", HOY),
        ("ayer en la mañana gasté 5 en bus", AYER),
        ("anoche gasté 5 en un taxi", AYER),
    ],
)
def test_fecha_admitida(frase, fecha):
    leido = leer(frase)
    assert (leido.fecha, leido.avisos) == (fecha, ())
