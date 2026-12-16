"""Vigencia de fechas límite sin importar la zona horaria que devuelva la base."""

from datetime import UTC, datetime, timedelta, timezone

import pytest

from app.models.usuario import ahora
from app.services.auth_service import vigente

GUAYAQUIL = timezone(timedelta(hours=-5))


@pytest.mark.parametrize(
    ("desfase", "esperado"),
    [(timedelta(minutes=10), True), (timedelta(minutes=-10), False)],
)
def test_fecha_sin_zona_se_interpreta_como_utc(desfase, esperado):
    limite = (ahora() + desfase).replace(tzinfo=None)
    assert vigente(limite) is esperado


@pytest.mark.parametrize(
    ("desfase", "esperado"),
    [(timedelta(minutes=10), True), (timedelta(minutes=-10), False)],
)
def test_fecha_con_otra_zona_se_convierte_sin_desplazarla(desfase, esperado):
    # Con replace(tzinfo=UTC) este instante se movería cinco horas y el resultado sería falso.
    limite = (datetime.now(UTC) + desfase).astimezone(GUAYAQUIL)
    assert vigente(limite) is esperado
