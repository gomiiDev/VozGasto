"""Montos en cifras y en palabras (RF10, hallazgo H5)."""

from decimal import Decimal

import pytest

from app.nlp.montos import buscar_monto, convertir_cifra
from app.nlp.texto import dividir


@pytest.mark.parametrize(
    ("texto", "esperado"),
    [
        ("12", "12"),
        ("4,50", "4.50"),
        ("4.5", "4.5"),
        ("1.200", "1200"),
        ("1,200", "1200"),
        ("1.200,50", "1200.50"),
        ("1,200.50", "1200.50"),
        ("1.200.000", "1200000"),
        ("0.125", "0.125"),
    ],
)
def test_convertir_cifra(texto, esperado):
    assert convertir_cifra(texto) == Decimal(esperado)


@pytest.mark.parametrize(
    ("frase", "esperado"),
    [
        ("gasté $12 en comida", "12"),
        ("gasté 12$ en comida", "12"),
        ("gasté 4,50 en el almuerzo", "4.50"),
        ("pagué un dólar cincuenta de bus", "1.50"),
        ("pagué 1 dólar 50 de bus", "1.50"),
        ("uno cincuenta de bus", "1.50"),
        ("gasté cinco con veinte", "5.20"),
        ("gasté 5 con 20 dólares", "5.20"),
        ("gasté 5 con 5", "5.05"),
        ("gasté cinco con cinco dólares", "5.05"),
        ("gasté un dólar y medio en pan", "1.50"),
        ("gasté medio dólar en pan", "0.50"),
        ("gasté 50 centavos en pan", "0.50"),
        ("gasté 3 dólares y 25 centavos", "3.25"),
        ("gasté treinta y cinco dólares con cincuenta centavos", "35.50"),
        ("gasté veintidós dólares", "22"),
        ("pagué cien dólares", "100"),
        ("pagué ciento veinte dólares", "120"),
        ("pagué mil dólares", "1000"),
        ("pagué mil doscientos cincuenta", "1250"),
        ("pagué 2 mil de arriendo", "2000"),
        ("pagué tres mil quinientos de arriendo", "3500"),
    ],
)
def test_buscar_monto(frase, esperado):
    assert buscar_monto(dividir(frase)).valor == Decimal(esperado)


@pytest.mark.parametrize(
    ("frase", "esperado"),
    [
        ("compré 2 pizzas por 15 dólares", "15"),
        ("compré 2 pizzas por 15", "15"),
        ("gasté 12 por 2 pizzas", "12"),
        ("gasté 12 con 2 amigos", "12"),
        ("el 15 de diciembre pagué 30 de luz", "30"),
        ("hace 2 días pagué 8", "8"),
        ("a las 3 gasté 5 en un café", "5"),
        ("gasté 5 y 10 en bus", "5"),
        ("gasté 5 con 150 amigos", "5"),
        ("compré 2 20 dólares", "20"),
        ("gasté 8 dólares en 10 minutos", "8"),
        ("gasté 8 dólares 10 minutos", "8"),
    ],
)
def test_distingue_el_monto_de_otros_numeros(frase, esperado):
    assert buscar_monto(dividir(frase)).valor == Decimal(esperado)


@pytest.mark.parametrize(
    "frase", ["", "compré comida", "compré una pizza", "compré 2 pizzas", "hace 2 días", "$"]
)
def test_frase_sin_monto(frase):
    assert buscar_monto(dividir(frase)) is None
