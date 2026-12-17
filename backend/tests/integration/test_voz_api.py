"""Contrato de /api/voz/interpretar (CU10, CU11; HU8, HU9; RN1, RN3, RN6)."""

import logging
from datetime import date, timedelta

import pytest

RUTA = "/api/voz/interpretar"
HOY = date.today()


def interpretar(cliente, texto):
    respuesta = cliente.post(RUTA, json={"texto": texto, "fecha_local": HOY.isoformat()})
    assert respuesta.status_code == 200, respuesta.text
    return respuesta.json()


def test_gasto_hu8_c1(cliente):
    assert interpretar(cliente, "gasté 12 dólares en comida") == {
        "texto": "gasté 12 dólares en comida",
        "tipo": "GASTO",
        "monto": 12.0,
        "fecha": HOY.isoformat(),
        "categoria_id": 1,
        "categoria": "Alimentación",
        "fuente": None,
        "descripcion": "Comida",
        "avisos": [],
    }


def test_gasto_de_ayer_hu8_c2(cliente):
    propuesta = interpretar(cliente, "ayer pagué un dólar cincuenta de bus")
    assert propuesta["monto"] == 1.5
    assert propuesta["categoria"] == "Transporte"
    assert propuesta["fecha"] == (HOY - timedelta(days=1)).isoformat()


def test_frase_sin_monto_hu8_cr(cliente):
    propuesta = interpretar(cliente, "compré comida")
    assert propuesta["monto"] is None
    assert propuesta["avisos"] == [{"codigo": "SIN_MONTO", "mensaje": "No entendí el monto"}]


def test_ingreso_hu9_c1(cliente):
    propuesta = interpretar(cliente, "me pagaron 800 de salario")
    assert (propuesta["tipo"], propuesta["monto"]) == ("INGRESO", 800.0)
    assert propuesta["fuente"] == "Salario"
    assert propuesta["categoria_id"] is None


def test_interpretar_no_guarda_nada_rn3(cliente):
    interpretar(cliente, "gasté 12 dólares en comida")
    assert cliente.get("/api/movimientos").json() == []


def test_la_propuesta_confirmada_se_guarda_con_origen_voz(cliente):
    propuesta = interpretar(cliente, "gasté 12 dólares en comida")
    datos = {c: propuesta[c] for c in ("tipo", "monto", "fecha", "categoria_id", "descripcion")}
    respuesta = cliente.post("/api/movimientos", json={**datos, "origen": "VOZ"})
    assert respuesta.status_code == 201, respuesta.text
    assert respuesta.json()["origen"] == "VOZ"


def test_usa_las_categorias_propias_mientras_estan_activas(cliente):
    creada = cliente.post("/api/categorias", json={"nombre": "Mascotas"}).json()
    frase = "gasté 5 en mascotas"
    assert interpretar(cliente, frase)["categoria_id"] == creada["id"]

    cliente.patch(f"/api/categorias/{creada['id']}/baja")
    assert interpretar(cliente, frase)["categoria"] == "Otros"


def test_no_usa_categorias_de_otro_usuario_rn6(cliente):
    cliente.post("/api/categorias", json={"nombre": "Mascotas"})
    otro = cliente.post(
        "/api/auth/registro",
        json={"nombre": "Otra", "correo": "otra@example.com", "contrasena": "PruebaSegura123"},
    ).json()
    cliente.headers["Authorization"] = f"Bearer {otro['access_token']}"
    assert interpretar(cliente, "gasté 5 en mascotas")["categoria"] == "Otros"


@pytest.mark.parametrize(
    "cambio",
    [
        {"texto": ""},
        {"texto": " a "},
        {"texto": "a" * 201},
        {"fecha_local": "16/12/2026"},
        {"fecha_local": None},
        {"usuario_id": 2},
    ],
)
def test_datos_invalidos_responden_400(cliente, cambio):
    cuerpo = {"texto": "gasté 5", "fecha_local": HOY.isoformat(), **cambio}
    assert cliente.post(RUTA, json=cuerpo).status_code == 400


def test_fecha_del_telefono_imposible_responde_409(cliente):
    cuerpo = {"texto": "gasté 5", "fecha_local": (HOY + timedelta(days=30)).isoformat()}
    assert cliente.post(RUTA, json=cuerpo).status_code == 409


def test_sin_token_responde_401(cliente_anonimo):
    cuerpo = {"texto": "gasté 5", "fecha_local": HOY.isoformat()}
    assert cliente_anonimo.post(RUTA, json=cuerpo).status_code == 401


def test_la_frase_no_queda_en_los_registros(cliente, caplog):
    with caplog.at_level(logging.DEBUG):
        interpretar(cliente, "gasté 12 dólares en comida secreta")
    assert "secreta" not in caplog.text
