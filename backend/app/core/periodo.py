"""Utilidades de mes calendario. Un movimiento se imputa al mes de su fecha (RN2)."""

from datetime import date, timedelta

ANIO_MINIMO = 2000
ANIO_MAXIMO = 2100


def inicio_de_mes(anio: int, mes: int) -> date:
    return date(anio, mes, 1)


def rango_de_mes(anio: int, mes: int) -> tuple[date, date]:
    """Primer y último día del mes, ambos incluidos."""
    inicio = inicio_de_mes(anio, mes)
    siguiente = date(anio + 1, 1, 1) if mes == 12 else date(anio, mes + 1, 1)
    return inicio, siguiente - timedelta(days=1)


def mes_actual() -> tuple[int, int]:
    hoy = date.today()
    return hoy.year, hoy.month
