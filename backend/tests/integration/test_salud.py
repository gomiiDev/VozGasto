def test_salud_responde_ok_con_el_perfil_test(cliente):
    respuesta = cliente.get("/api/salud")

    assert respuesta.status_code == 200
    assert respuesta.json() == {"estado": "ok", "entorno": "test"}


def test_respuestas_incluyen_cabeceras_de_seguridad(cliente):
    respuesta = cliente.get("/api/salud")

    assert respuesta.headers["X-Content-Type-Options"] == "nosniff"
    assert respuesta.headers["X-Frame-Options"] == "DENY"


def test_documentacion_openapi_disponible_en_test(cliente):
    assert cliente.get("/docs").status_code == 200
