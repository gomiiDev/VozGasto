"""Contrato de /api/presupuesto y /api/limites (CU13, CU14; RF12 a RF14; RN2, RN7)."""

from datetime import date, timedelta

import pytest

HOY = date.today()
ID_ALIMENTACION = 1
ID_TRANSPORTE = 2
ID_SERVICIOS = 4


def movimiento(cliente, tipo, monto, fecha=HOY, **extra):
    cuerpo = {"tipo": tipo, "monto": monto, "fecha": fecha.isoformat(), **extra}
    respuesta = cliente.post("/api/movimientos", json=cuerpo)
    assert respuesta.status_code == 201, respuesta.text


def limite(cliente, categoria_id, monto, anio=HOY.year, mes=HOY.month):
    return cliente.post(
        "/api/limites",
        json={"categoria_id": categoria_id, "anio": anio, "mes": mes, "monto_limite": monto},
    )


def test_resumen_sin_movimientos_es_cero(cliente):
    resumen = cliente.get("/api/presupuesto").json()

    assert resumen["anio"] == HOY.year
    assert resumen["mes"] == HOY.month
    assert resumen["ingresos"] == 0
    assert resumen["disponible"] == 0
    assert resumen["porcentaje_usado"] is None
    assert resumen["categorias"] == []


def test_presupuesto_es_la_suma_de_ingresos_del_mes(cliente):
    movimiento(cliente, "INGRESO", 450, fuente="Sueldo")
    movimiento(cliente, "INGRESO", 50, fuente="Venta")
    movimiento(cliente, "GASTO", 125, categoria_id=ID_ALIMENTACION)
    # RN2: lo del mes anterior no se traslada.
    mes_pasado = HOY.replace(day=1) - timedelta(days=1)
    movimiento(cliente, "INGRESO", 1000, fecha=mes_pasado, fuente="Otro mes")

    resumen = cliente.get("/api/presupuesto").json()

    assert resumen["ingresos"] == 500
    assert resumen["gastos"] == 125
    assert resumen["disponible"] == 375
    assert resumen["porcentaje_usado"] == 25


def test_saldo_negativo_se_permite(cliente):
    # RN7: un gasto real se registra aunque deje saldo negativo.
    movimiento(cliente, "GASTO", 30, categoria_id=ID_ALIMENTACION)

    assert cliente.get("/api/presupuesto").json()["disponible"] == -30


@pytest.mark.parametrize(
    ("gastado", "nivel", "porcentaje"),
    [(10, "NORMAL", 20), (40, "ALERTA", 80), (50, "ALERTA", 100), (60, "EXCEDIDO", 120)],
)
def test_nivel_del_limite(cliente, gastado, nivel, porcentaje):
    limite(cliente, ID_ALIMENTACION, 50)
    movimiento(cliente, "GASTO", gastado, categoria_id=ID_ALIMENTACION)

    categoria = cliente.get("/api/presupuesto").json()["categorias"][0]

    assert categoria["categoria"] == "Alimentación"
    assert categoria["nivel"] == nivel
    assert categoria["porcentaje"] == porcentaje
    assert categoria["disponible"] == 50 - gastado


def test_categorias_sin_limite_muestran_solo_su_gasto(cliente):
    movimiento(cliente, "GASTO", 3, categoria_id=ID_TRANSPORTE)

    categoria = cliente.get("/api/presupuesto").json()["categorias"][0]

    assert categoria["gastado"] == 3
    assert categoria["limite"] is None
    assert categoria["nivel"] is None


def test_crud_de_limites(cliente):
    creado = limite(cliente, ID_SERVICIOS, 24)
    assert creado.status_code == 201
    datos = creado.json()
    assert creado.headers["Location"] == f"/api/limites/{datos['id']}"
    assert datos["categoria"] == "Servicios"
    assert datos["monto_limite"] == 24

    cambiado = cliente.put(f"/api/limites/{datos['id']}", json={"monto_limite": 30})
    assert cambiado.json()["monto_limite"] == 30
    assert [l["id"] for l in cliente.get("/api/limites").json()] == [datos["id"]]  # noqa: E741

    assert cliente.delete(f"/api/limites/{datos['id']}").status_code == 204
    assert cliente.get("/api/limites").json() == []


def test_limite_repetido_en_el_mes_responde_409(cliente):
    limite(cliente, ID_ALIMENTACION, 50)

    respuesta = limite(cliente, ID_ALIMENTACION, 70)

    assert respuesta.status_code == 409
    assert respuesta.json()["detail"] == "Esa categoría ya tiene un límite en ese mes"


@pytest.mark.parametrize("monto", [0, -10])
def test_limite_cero_o_negativo_responde_400(cliente, monto):
    # CU13 4a / HU11: el límite debe ser mayor que 0.
    assert limite(cliente, ID_ALIMENTACION, monto).status_code == 400


def test_limite_de_categoria_inexistente_responde_404(cliente):
    assert limite(cliente, 99, 50).status_code == 404


def test_limites_de_otro_usuario_responden_404(cliente):
    ajeno = limite(cliente, ID_ALIMENTACION, 50).json()
    otra = cliente.post(
        "/api/auth/registro",
        json={"nombre": "Otra", "correo": "otra@example.com", "contrasena": "OtraSegura123"},
    ).json()
    cliente.headers["Authorization"] = f"Bearer {otra['access_token']}"

    assert cliente.get("/api/limites").json() == []
    assert cliente.put(f"/api/limites/{ajeno['id']}", json={"monto_limite": 1}).status_code == 404
    assert cliente.delete(f"/api/limites/{ajeno['id']}").status_code == 404
