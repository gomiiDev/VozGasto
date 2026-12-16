"""Tabla de respuestas esperadas de /api/categorias, automatizada.

En el perfil test no se cargan datos de ejemplo: solo existen las 8 predefinidas (ids 1 a 8).
"""

import pytest

RUTA = "/api/categorias"
ID_ALIMENTACION = 1
TOTAL_PREDEFINIDAS = 8
PROBLEMA = "application/problem+json"


def crear(cliente, nombre: str):
    return cliente.post(RUTA, json={"nombre": nombre})


def test_listar_devuelve_las_ocho_predefinidas(cliente):
    respuesta = cliente.get(RUTA)

    assert respuesta.status_code == 200
    categorias = respuesta.json()
    assert len(categorias) == TOTAL_PREDEFINIDAS
    assert all(c["predefinida"] for c in categorias)
    assert categorias[0]["nombre"] == "Alimentación"


def test_obtener_inexistente_responde_404_con_problem_details(cliente):
    respuesta = cliente.get(f"{RUTA}/99")

    assert respuesta.status_code == 404
    assert respuesta.headers["content-type"].startswith(PROBLEMA)
    assert respuesta.json()["detail"] == "No existe la categoría 99"


def test_crear_valida_responde_201_con_location(cliente):
    respuesta = crear(cliente, "  Viajes  ")

    assert respuesta.status_code == 201
    cuerpo = respuesta.json()
    assert respuesta.headers["Location"] == f"{RUTA}/{cuerpo['id']}"
    assert cuerpo == {"id": 9, "nombre": "Viajes", "predefinida": False, "estado": "ACTIVA"}


@pytest.mark.parametrize(
    "cuerpo",
    [
        {"nombre": ""},
        {"nombre": "   "},
        {"nombre": "A"},
        {"nombre": "x" * 41},
        {"nombre": "Viajes123"},
        {"nombre": "<script>"},
        {},
        {"nombre": "Viajes", "usuario_id": 2},
    ],
)
def test_crear_con_datos_invalidos_responde_400(cliente, cuerpo):
    respuesta = cliente.post(RUTA, json=cuerpo)

    assert respuesta.status_code == 400
    assert respuesta.headers["content-type"].startswith(PROBLEMA)
    assert respuesta.json()["errores"]


@pytest.mark.parametrize(
    "nombre", ["Alimentación", "ALIMENTACIÓN", "alimentacion", "Viajes", "VIAJES", "viájes"]
)
def test_crear_con_nombre_repetido_responde_409(cliente, nombre):
    crear(cliente, "Viajes")

    respuesta = crear(cliente, nombre)

    assert respuesta.status_code == 409
    assert respuesta.json()["detail"] == "Ya existe esa categoría"


def test_renombrar_personalizada_responde_200(cliente):
    creada = crear(cliente, "Viajes").json()

    respuesta = cliente.put(f"{RUTA}/{creada['id']}", json={"nombre": "Viajes y paseos"})

    assert respuesta.status_code == 200
    assert respuesta.json()["nombre"] == "Viajes y paseos"


def test_renombrar_con_el_mismo_nombre_no_es_duplicado(cliente):
    creada = crear(cliente, "Viajes").json()

    respuesta = cliente.put(f"{RUTA}/{creada['id']}", json={"nombre": "Viajes"})

    assert respuesta.status_code == 200


def test_renombrar_predefinida_responde_409(cliente):
    respuesta = cliente.put(f"{RUTA}/{ID_ALIMENTACION}", json={"nombre": "Comida"})

    assert respuesta.status_code == 409


def test_dar_de_baja_personalizada_responde_200_y_estado_eliminada(cliente):
    creada = crear(cliente, "Viajes").json()

    respuesta = cliente.patch(f"{RUTA}/{creada['id']}/baja")

    assert respuesta.status_code == 200
    assert respuesta.json()["estado"] == "ELIMINADA"


def test_dar_de_baja_predefinida_responde_409(cliente):
    respuesta = cliente.patch(f"{RUTA}/{ID_ALIMENTACION}/baja")

    assert respuesta.status_code == 409
    assert "predefinidas" in respuesta.json()["detail"]


def test_dar_de_baja_dos_veces_responde_409(cliente):
    creada = crear(cliente, "Viajes").json()
    cliente.patch(f"{RUTA}/{creada['id']}/baja")

    respuesta = cliente.patch(f"{RUTA}/{creada['id']}/baja")

    assert respuesta.status_code == 409


def test_nombre_de_una_eliminada_se_puede_volver_a_usar(cliente):
    creada = crear(cliente, "Viajes").json()
    cliente.patch(f"{RUTA}/{creada['id']}/baja")

    assert crear(cliente, "Viajes").status_code == 201


def test_listar_filtra_por_estado(cliente):
    creada = crear(cliente, "Viajes").json()
    cliente.patch(f"{RUTA}/{creada['id']}/baja")

    eliminadas = cliente.get(RUTA, params={"estado": "ELIMINADA"}).json()

    assert [c["nombre"] for c in eliminadas] == ["Viajes"]


@pytest.mark.parametrize("ruta", [f"{RUTA}/0", f"{RUTA}/abc", f"{RUTA}?estado=OTRO"])
def test_parametros_invalidos_responden_400(cliente, ruta):
    assert cliente.get(ruta).status_code == 400


def test_json_mal_formado_responde_400_con_problem_details(cliente):
    respuesta = cliente.post(
        RUTA, content=b'{"nombre": ', headers={"Content-Type": "application/json"}
    )

    assert respuesta.status_code == 400
    assert respuesta.headers["content-type"].startswith(PROBLEMA)


def test_metodo_no_permitido_responde_405_con_problem_details(cliente):
    respuesta = cliente.delete(f"{RUTA}/1")

    assert respuesta.status_code == 405
    assert respuesta.headers["content-type"].startswith(PROBLEMA)
    assert "Allow" in respuesta.headers


def test_operaciones_sobre_inexistente_responden_404(cliente):
    assert cliente.put(f"{RUTA}/99", json={"nombre": "Viajes"}).status_code == 404
    assert cliente.patch(f"{RUTA}/99/baja").status_code == 404
