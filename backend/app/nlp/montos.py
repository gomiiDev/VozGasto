"""Reconocimiento del monto, en cifras o en palabras («4,50», «un dólar cincuenta»)."""

import re
from dataclasses import dataclass
from decimal import Decimal

from app.nlp.texto import Palabra

_DIRECTOS = {
    nombre: valor
    for valor, nombres in enumerate(
        (
            "un uno una",
            "dos",
            "tres",
            "cuatro",
            "cinco",
            "seis",
            "siete",
            "ocho",
            "nueve",
            "diez",
            "once",
            "doce",
            "trece",
            "catorce",
            "quince",
            "dieciseis",
            "diecisiete",
            "dieciocho",
            "diecinueve",
            "veinte",
            "veintiun veintiuno veintiuna",
            "veintidos",
            "veintitres",
            "veinticuatro",
            "veinticinco",
            "veintiseis",
            "veintisiete",
            "veintiocho",
            "veintinueve",
        ),
        start=1,
    )
    for nombre in nombres.split()
}
_DECENAS = {
    "treinta": 30,
    "cuarenta": 40,
    "cincuenta": 50,
    "sesenta": 60,
    "setenta": 70,
    "ochenta": 80,
    "noventa": 90,
}
_CENTENAS = {
    "cien": 100,
    "ciento": 100,
    "doscientos": 200,
    "trescientos": 300,
    "cuatrocientos": 400,
    "quinientos": 500,
    "seiscientos": 600,
    "setecientos": 700,
    "ochocientos": 800,
    "novecientos": 900,
}
_ARTICULOS = {"un", "una", "uno"}
_MONEDA = {"$", "dolar", "dolares", "dolaritos", "usd"}
_CENTAVOS = {"centavo", "centavos", "centavitos", "ctv", "ctvs"}
_MEDIO = {"medio", "media"}
# Un número seguido de estas palabras no es dinero: es tiempo o una cantidad.
_NO_ES_DINERO = {
    *("dia", "dias", "semana", "semanas", "mes", "meses", "hora", "horas", "minutos"),
    *("libra", "libras", "kilo", "kilos", "litro", "litros", "personas", "veces"),
    *("enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto"),
    *("septiembre", "octubre", "noviembre", "diciembre"),
}
_COMPRAR = {"compre", "compramos"}
_CONECTORES = {"a", "al", "con", "de", "del", "el", "en", "la", "para", "por", "y"}


@dataclass(frozen=True)
class Monto:
    valor: Decimal
    inicio: int
    fin: int  # posición siguiente a la última palabra del monto
    con_moneda: bool


def convertir_cifra(texto: str) -> Decimal:
    """«4,50» y «4.50» son 4.50; «1.200» y «1,200» son 1200; «1.200,50» es 1200.50."""
    partes = re.split(r"[.,]", texto)
    if len(partes) == 1:
        return Decimal(texto)
    separadores = re.findall(r"[.,]", texto)
    ultimo_es_decimal = (
        len(partes[-1]) != 3 or partes[0] == "0"
        if len(separadores) == 1
        else separadores[-1] != separadores[0]
    )
    if ultimo_es_decimal:
        return Decimal(f"{''.join(partes[:-1])}.{partes[-1]}")
    return Decimal("".join(partes))


def buscar_monto(palabras: list[Palabra]) -> Monto | None:
    """El monto de la frase. Entre varios números, gana el que nombra la moneda."""
    candidatos = []
    i = 0
    while i < len(palabras):
        monto = _leer_monto(palabras, i)
        if monto is None:
            i += 1
            continue
        if monto.con_moneda:
            return monto
        if _puede_ser_dinero(palabras, monto):
            candidatos.append(monto)
        i = monto.fin
    if not candidatos:
        return None
    # «compré 2 pizzas por 15»: si hay otro número, el que va junto a un nombre es la cantidad.
    sueltos = [m for m in candidatos if not _cuenta_cosas(palabras, m)]
    return (sueltos or candidatos)[0]


def _clave(palabras: list[Palabra], i: int) -> str:
    return palabras[i].clave if 0 <= i < len(palabras) else ""


def _cuenta_cosas(palabras: list[Palabra], monto: Monto) -> bool:
    siguiente = _clave(palabras, monto.fin)
    return siguiente != "" and siguiente not in _CONECTORES


def _puede_ser_dinero(palabras: list[Palabra], monto: Monto) -> bool:
    anterior, siguiente = _clave(palabras, monto.inicio - 1), _clave(palabras, monto.fin)
    if siguiente in _NO_ES_DINERO or anterior == "las":  # «a las 3»
        return False
    if siguiente == "de" and _clave(palabras, monto.fin + 1) in _NO_ES_DINERO:
        return False  # «el 15 de diciembre»
    if monto.fin - monto.inicio == 1 and _clave(palabras, monto.inicio) in _ARTICULOS:
        return False  # «compré una pizza»
    return not (anterior in _COMPRAR and _cuenta_cosas(palabras, monto))  # «compré 2 pizzas»


def _leer_monto(palabras: list[Palabra], inicio: int) -> Monto | None:
    i = inicio
    con_moneda = _clave(palabras, i) == "$"
    if con_moneda:
        i += 1
    if _clave(palabras, i) in _MEDIO and _clave(palabras, i + 1) in _MONEDA:
        return Monto(Decimal("0.50"), inicio, i + 2, True)  # «medio dólar»
    leido = _leer_numero(palabras, i)
    if leido is None:
        return None
    valor, i = leido
    if _clave(palabras, i) in _CENTAVOS:
        return Monto(valor / 100, inicio, i + 1, True)
    if _clave(palabras, i) in _MONEDA:
        con_moneda = True
        i += 1
    if valor == valor.to_integral_value():
        centavos, i = _leer_centavos(palabras, i, valor, con_moneda)
        valor += centavos
        if _clave(palabras, i) in _MONEDA:  # «cinco con veinte dólares»
            con_moneda = True
            i += 1
    return Monto(valor, inicio, i, con_moneda)


def _leer_centavos(
    palabras: list[Palabra], i: int, entero: Decimal, con_moneda: bool
) -> tuple[Decimal, int]:
    """Lo que sigue al entero: «con veinte», «cincuenta», «y medio» o «50 centavos»."""
    nada = Decimal(0), i
    conector = _clave(palabras, i) if _clave(palabras, i) in {"con", "y"} else ""
    j = i + 1 if conector else i
    if conector == "y" and _clave(palabras, j) in _MEDIO:
        return Decimal("0.50"), j + 1
    leido = _leer_numero(palabras, j)
    if leido is None:
        return nada
    valor, fin = leido
    if valor != valor.to_integral_value() or valor >= 100:
        return nada
    if _clave(palabras, fin) in _CENTAVOS:
        return valor / 100, fin + 1
    if _clave(palabras, fin) in _NO_ES_DINERO:
        return nada
    if conector == "con":
        # «12 con 2 amigos» no son centavos.
        cosas = valor < 10 and _clave(palabras, fin) not in _CONECTORES | _MONEDA | {""}
        return nada if cosas else (valor / 100, fin)
    # Sin «con» ni «centavos» solo se aceptan dos cifras: «un dólar cincuenta», «uno cincuenta».
    if _clave(palabras, fin) in _MONEDA:
        return nada
    if valor >= 10 and (con_moneda or (not conector and entero < 100)):
        return valor / 100, fin
    return nada


def _leer_numero(palabras: list[Palabra], i: int) -> tuple[Decimal, int] | None:
    if i >= len(palabras):
        return None
    if palabras[i].es_cifra:
        valor, i = convertir_cifra(palabras[i].clave), i + 1
        return (valor * 1000, i + 1) if _clave(palabras, i) == "mil" else (valor, i)
    miles = _leer_menor_de_mil(palabras, i)
    if miles is None and _clave(palabras, i) != "mil":
        return None
    valor, i = miles or (1, i)
    if _clave(palabras, i) == "mil":
        resto, i = _leer_menor_de_mil(palabras, i + 1) or (0, i + 1)
        valor = valor * 1000 + resto
    return Decimal(valor), i


def _leer_menor_de_mil(palabras: list[Palabra], i: int) -> tuple[int, int] | None:
    inicio, valor = i, 0
    if _clave(palabras, i) in _CENTENAS:
        valor += _CENTENAS[_clave(palabras, i)]
        i += 1
    if _clave(palabras, i) in _DECENAS:
        valor += _DECENAS[_clave(palabras, i)]
        i += 1
        unidad = _DIRECTOS.get(_clave(palabras, i + 1), 10)
        if _clave(palabras, i) == "y" and unidad < 10:
            valor += unidad
            i += 2
    elif _clave(palabras, i) in _DIRECTOS:
        valor += _DIRECTOS[_clave(palabras, i)]
        i += 1
    return (valor, i) if i > inicio else None
