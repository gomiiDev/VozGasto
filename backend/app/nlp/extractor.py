"""Intérprete de frases dictadas (RF10): de «gasté 12 dólares en comida» a una propuesta.

Usa reglas, sin red ni base de datos. No guarda nada: la persona confirma la propuesta (RN3).
"""

import enum
from collections.abc import Sequence
from dataclasses import dataclass
from datetime import date, timedelta
from decimal import Decimal

from app.models.categoria import Categoria
from app.models.movimiento import (
    LONGITUD_MAXIMA_DESCRIPCION,
    LONGITUD_MAXIMA_FUENTE,
    MONTO_MAXIMO,
    TipoMovimiento,
)
from app.nlp.montos import Monto, buscar_monto
from app.nlp.texto import Palabra, buscar_expresion, dividir
from app.nlp.vocabulario import (
    AYER,
    CATEGORIA_POR_DEFECTO,
    DIAS_DE_LA_SEMANA,
    MESES,
    NOMBRES_INGRESO,
    RELLENO,
    SINONIMOS,
    VERBOS_COMIDA,
    VERBOS_GASTO,
    VERBOS_INGRESO,
)


class CodigoAviso(enum.StrEnum):
    SIN_MONTO = "SIN_MONTO"
    MONTO_INVALIDO = "MONTO_INVALIDO"
    FECHA_NO_ADMITIDA = "FECHA_NO_ADMITIDA"
    SIN_FUENTE = "SIN_FUENTE"


MENSAJES = {
    CodigoAviso.SIN_MONTO: "No entendí el monto",
    CodigoAviso.MONTO_INVALIDO: (
        "El monto debe ser mayor que 0, de hasta $10.000 y con 2 decimales como máximo"
    ),
    CodigoAviso.FECHA_NO_ADMITIDA: "Solo entiendo «hoy» y «ayer». Revisa la fecha",
    CodigoAviso.SIN_FUENTE: "No entendí de dónde viene el ingreso",
}


@dataclass(frozen=True)
class Interpretacion:
    tipo: TipoMovimiento
    monto: Decimal | None
    fecha: date
    categoria: Categoria | None
    fuente: str | None
    descripcion: str | None
    avisos: tuple[CodigoAviso, ...]


def interpretar(texto: str, categorias: Sequence[Categoria], hoy: date) -> Interpretacion:
    """`categorias` son las activas que ve el usuario; `hoy` es la fecha de su teléfono."""
    palabras = dividir(texto)
    avisos: list[CodigoAviso] = []

    monto = buscar_monto(palabras)
    if monto is None:
        avisos.append(CodigoAviso.SIN_MONTO)
    elif not _es_valido(monto.valor):
        avisos.append(CodigoAviso.MONTO_INVALIDO)

    fecha, posiciones_fecha, admitida = _buscar_fecha(palabras, hoy)
    if not admitida:
        avisos.append(CodigoAviso.FECHA_NO_ADMITIDA)

    tipo = _buscar_tipo(palabras)
    resto = _quitar_lo_entendido(palabras, monto, posiciones_fecha)
    categoria = fuente = descripcion = None
    if tipo == TipoMovimiento.GASTO:
        categoria = _buscar_categoria(palabras, categorias)
        descripcion = _resumir(resto, LONGITUD_MAXIMA_DESCRIPCION)
        if descripcion and categoria and Categoria.clave(descripcion) == _clave_de(categoria):
            descripcion = None  # repetiría el nombre de la categoría
    else:
        fuente = _resumir(resto, LONGITUD_MAXIMA_FUENTE)
        if fuente is None:
            avisos.append(CodigoAviso.SIN_FUENTE)

    return Interpretacion(
        tipo=tipo,
        monto=monto.valor if monto else None,
        fecha=fecha,
        categoria=categoria,
        fuente=fuente,
        descripcion=descripcion,
        avisos=tuple(avisos),
    )


def _es_valido(valor: Decimal) -> bool:
    """RN1: mayor que 0, máximo 10 000 y hasta 2 decimales."""
    return 0 < valor <= MONTO_MAXIMO and valor == round(valor, 2)


def _clave_de(categoria: Categoria) -> str:
    return Categoria.clave(categoria.nombre)


def _primera(palabras: list[Palabra], expresiones: Sequence[str]) -> int | None:
    posiciones = [buscar_expresion(palabras, e) for e in expresiones]
    return min((p for p in posiciones if p is not None), default=None)


def _buscar_tipo(palabras: list[Palabra]) -> TipoMovimiento:
    """Decide el primer verbo reconocido; sin verbo, es gasto salvo «sueldo», «beca», etc."""
    ingreso = _primera(palabras, VERBOS_INGRESO)
    gasto = _primera(palabras, VERBOS_GASTO + VERBOS_COMIDA)
    if ingreso is None and gasto is None:
        es_ingreso = _primera(palabras, NOMBRES_INGRESO) is not None
    else:
        es_ingreso = ingreso is not None and (gasto is None or ingreso < gasto)
    return TipoMovimiento.INGRESO if es_ingreso else TipoMovimiento.GASTO


def _buscar_fecha(palabras: list[Palabra], hoy: date) -> tuple[date, set[int], bool]:
    """Fecha, posiciones de las palabras que la nombran y si la entendemos (D3)."""
    claves = [p.clave for p in palabras]
    usadas: set[int] = set()
    fecha, admitida = hoy, True
    for i, clave in enumerate(claves):
        anterior = claves[i - 1] if i else ""
        if clave in AYER:
            usadas.add(i)
            if claves[max(0, i - 2) : i] == ["antes", "de"]:
                usadas |= {i - 2, i - 1}
                admitida = False
            else:
                fecha = hoy - timedelta(days=1)
        elif clave in {"anteayer", "antier", *DIAS_DE_LA_SEMANA}:
            usadas.add(i)
            admitida = False
        elif clave == "manana":
            usadas.add(i)
            # «esta mañana» y «en la mañana» son una hora del día, no el día siguiente.
            if anterior in {"esta", "la"}:
                usadas.add(i - 1)
            else:
                admitida = False
        elif clave in MESES and anterior == "de":
            usadas |= {i, i - 1}
            if i >= 2 and palabras[i - 2].es_cifra:
                usadas.add(i - 2)
            admitida = False
        elif clave == "hace" and i + 2 < len(claves):
            if claves[i + 2] in {"dia", "dias", "semana", "semanas", "mes", "meses"}:
                usadas |= {i, i + 1, i + 2}
                admitida = False
        elif clave in {"semana", "mes"} and claves[i + 1 : i + 2] == ["pasado"]:
            usadas |= {i, i + 1}
            admitida = False
        elif clave == "semana" and claves[i + 1 : i + 2] == ["pasada"]:
            usadas |= {i, i + 1}
            admitida = False
    return (fecha if admitida else hoy), usadas, admitida


def _buscar_categoria(palabras: list[Palabra], categorias: Sequence[Categoria]) -> Categoria | None:
    """Primero los nombres de las categorías del usuario y después los sinónimos (4c: Otros)."""
    por_clave = {_clave_de(c): c for c in categorias}
    otros = por_clave.pop(Categoria.clave(CATEGORIA_POR_DEFECTO), None)
    por_nombre = [
        # Las propias van antes que las predefinidas, y las de nombre largo antes que las cortas.
        (categoria.predefinida, posicion, -len(clave), categoria)
        for clave, categoria in por_clave.items()
        if (posicion := buscar_expresion(palabras, clave)) is not None
    ]
    if por_nombre:
        return min(por_nombre, key=lambda opcion: opcion[:3])[3]
    por_sinonimo = [
        (posicion, -len(sinonimo), categoria)
        for nombre, sinonimos in SINONIMOS.items()
        if (categoria := por_clave.get(Categoria.clave(nombre))) is not None
        for sinonimo in sinonimos
        if (posicion := buscar_expresion(palabras, sinonimo)) is not None
    ]
    if por_sinonimo:
        return min(por_sinonimo, key=lambda opcion: opcion[:2])[2]
    return otros


def _quitar_lo_entendido(
    palabras: list[Palabra], monto: Monto | None, posiciones_fecha: set[int]
) -> list[Palabra]:
    """La frase sin el monto, la fecha ni los verbos: queda en qué fue o de dónde vino."""
    quitar = set(posiciones_fecha)
    if monto:
        quitar |= set(range(monto.inicio, monto.fin))
    for verbo in VERBOS_INGRESO + VERBOS_GASTO + VERBOS_COMIDA:
        inicio = buscar_expresion(palabras, verbo)
        if inicio is not None:
            quitar |= set(range(inicio, inicio + len(verbo.split())))
    return [p for i, p in enumerate(palabras) if i not in quitar]


def _resumir(palabras: list[Palabra], maximo: int) -> str | None:
    inicio, fin = 0, len(palabras)
    while inicio < fin and palabras[inicio].clave in RELLENO:
        inicio += 1
    while fin > inicio and palabras[fin - 1].clave in RELLENO:
        fin -= 1
    texto = ""
    for palabra in palabras[inicio:fin]:
        ampliado = f"{texto} {palabra.original}".strip()
        if len(ampliado) > maximo:
            break
        texto = ampliado
    return texto[0].upper() + texto[1:] if len(texto) >= 2 else None
