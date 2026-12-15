"""Contrato de /api/movimientos (CU06 a CU09, CU18; RF3 a RF6, RF16; RN1, RN4, RN6)."""

from datetime import date, timedelta

import pytest

RUTA = "/api/movimientos"
ID_ALIMENTACION = 1
ID_TRANSPORTE = 2
ID_OTROS = 8
HOY = date.today()


def gasto(monto=4.5, categoria_id=ID_ALIMENTACION, fecha=HOY, **extra):
    return {
        "tipo": "GASTO",
        "monto": monto,
        "fecha": fecha.isoformat(),
        "categoria_id": categoria_id,
        **extra,
    }


def ingreso(monto=450, fuente="Sueldo", fecha=HOY, **extra):
    return {
        "tipo": "INGRESO",
        "monto": monto,
        "fecha": fecha.isoformat(),
        "fuente": fuente,
        **extra,
    }


def crear(cliente, cuerpo):
    respuesta = cliente.post(RUTA, json=cuerpo)
    assert respuesta.status_code == 201, respuesta.text
    return respuesta.json()


def test_registrar_gasto_responde_201_con_location(cliente):
    respuesta = cliente.post(RUTA, json=gasto(descripcion="  Almuerzo  "))

    assert respuesta.status_code == 201
    cuerpo = respuesta.json()
    assert respuesta.headers["Location"] == f"{RUTA}/{cuerpo['id']}"
    assert cuerpo == {
        "id": cuerpo["id"],
        "tipo": "GASTO",
        "monto": 4.5,
        "fecha": HOY.isoformat(),
        "categoria_id": ID_ALIMENTACION,
        "categoria": "Alimentación",
        "fuente": None,
        "descripcion": "Almuerzo",
        "origen": "MANUAL",
    }


def test_registrar_ingreso_con_fuente(cliente):
    cuerpo = crear(cliente, ingreso())

    assert cuerpo["tipo"] == "INGRESO"
    assert cuerpo["fuente"] == "Sueldo"
    assert cuerpo["categoria_id"] is None


@pytest.mark.parametrize(
    "cuerpo",
    [
        gasto(monto=0),  # RN1: mayor que 0
        gasto(monto=-5),
        gasto(monto=10000.01),  # RN1: máximo 10 000
        gasto(monto=4.555),  # RN1: hasta 2 decimales
        gasto(fecha=HOY + timedelta(days=1)),  # RN1: sin fechas futuras
        gasto(categoria_id=None),  # RF4: el gasto lleva categoría
        gasto(fuente="Sueldo"),
        ingreso(fuente=None),  # RF3: el ingreso lleva fuente
        ingreso(fuente=" "),
        ingreso(categoria_id=ID_ALIMENTACION),
        gasto(usuario_id=2),
        {"tipo": "OTRO", "monto": 1, "fecha": HOY.isoformat()},
    ],
)
def test_datos_invalidos_responden_400(cliente, cuerpo):
    respuesta = cliente.post(RUTA, json=cuerpo)

    assert respuesta.status_code == 400, respuesta.text
    assert respuesta.json()["errores"]


def test_gasto_con_categoria_inexistente_responde_404(cliente):
    respuesta = cliente.post(RUTA, json=gasto(categoria_id=99))

    assert respuesta.status_code == 404
    assert respuesta.json()["detail"] == "No existe la categoría 99"


def test_listar_filtra_por_mes_tipo_y_categoria(cliente):
    crear(cliente, gasto(4.5))
    crear(cliente, gasto(0.45, categoria_id=ID_TRANSPORTE))
    crear(cliente, ingreso())
    mes_pasado = HOY.replace(day=1) - timedelta(days=1)
    crear(cliente, gasto(20, fecha=mes_pasado))

    todos = cliente.get(RUTA).json()
    gastos = cliente.get(RUTA, params={"tipo": "GASTO"}).json()
    transporte = cliente.get(RUTA, params={"categoria_id": ID_TRANSPORTE}).json()
    anterior = cliente.get(RUTA, params={"anio": mes_pasado.year, "mes": mes_pasado.month})

    assert len(todos) == 3
    assert {m["tipo"] for m in gastos} == {"GASTO"}
    assert len(gastos) == 2
    assert [m["monto"] for m in transporte] == [0.45]
    assert [m["monto"] for m in anterior.json()] == [20]


def test_editar_cambia_los_datos(cliente):
    creado = crear(cliente, gasto())

    respuesta = cliente.put(
        f"{RUTA}/{creado['id']}", json=gasto(12, categoria_id=ID_TRANSPORTE, descripcion="Taxi")
    )

    assert respuesta.status_code == 200
    assert respuesta.json()["monto"] == 12
    assert respuesta.json()["categoria"] == "Transporte"
    assert respuesta.json()["descripcion"] == "Taxi"


def test_eliminar_responde_204_y_desaparece(cliente):
    creado = crear(cliente, gasto())

    respuesta = cliente.delete(f"{RUTA}/{creado['id']}")

    assert respuesta.status_code == 204
    assert cliente.get(f"{RUTA}/{creado['id']}").status_code == 404


def test_movimientos_de_otro_usuario_responden_404(cliente):
    ajeno = crear(cliente, gasto())
    otra = cliente.post(
        "/api/auth/registro",
        json={"nombre": "Otra", "correo": "otra@example.com", "contrasena": "OtraSegura123"},
    ).json()
    cliente.headers["Authorization"] = f"Bearer {otra['access_token']}"

    assert cliente.get(RUTA).json() == []
    assert cliente.get(f"{RUTA}/{ajeno['id']}").status_code == 404
    assert cliente.put(f"{RUTA}/{ajeno['id']}", json=gasto()).status_code == 404
    assert cliente.delete(f"{RUTA}/{ajeno['id']}").status_code == 404


def test_sin_token_responde_401(cliente_anonimo):
    assert cliente_anonimo.get(RUTA).status_code == 401


def test_baja_de_categoria_pasa_sus_gastos_a_otros(cliente):
    categoria = cliente.post("/api/categorias", json={"nombre": "Mascotas"}).json()
    movimiento = crear(cliente, gasto(categoria_id=categoria["id"]))
    cliente.post(
        "/api/limites",
        json={
            "categoria_id": categoria["id"],
            "anio": HOY.year,
            "mes": HOY.month,
            "monto_limite": 50,
        },
    )

    cliente.patch(f"/api/categorias/{categoria['id']}/baja")

    # RN4: sus movimientos pasan a Otros; RN8: su límite se retira.
    assert cliente.get(f"{RUTA}/{movimiento['id']}").json()["categoria_id"] == ID_OTROS
    assert cliente.get("/api/limites").json() == []


def test_no_se_registra_en_categoria_dada_de_baja(cliente):
    categoria = cliente.post("/api/categorias", json={"nombre": "Mascotas"}).json()
    cliente.patch(f"/api/categorias/{categoria['id']}/baja")

    respuesta = cliente.post(RUTA, json=gasto(categoria_id=categoria["id"]))

    assert respuesta.status_code == 409
