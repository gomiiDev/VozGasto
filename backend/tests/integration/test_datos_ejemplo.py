"""El perfil dev carga 3 categorías de ejemplo además de las 8 predefinidas."""

from fastapi.testclient import TestClient

from app.core.config import get_settings
from app.main import crear_app


def test_perfil_dev_carga_tres_categorias_de_ejemplo(monkeypatch):
    monkeypatch.setenv("APP_ENV", "dev")
    get_settings.cache_clear()
    try:
        with TestClient(crear_app(get_settings())) as cliente:
            registro = cliente.post(
                "/api/auth/registro",
                json={
                    "nombre": "Demo",
                    "correo": "demo@example.com",
                    "contrasena": "PruebaSegura123",
                },
            )
            categorias = cliente.get(
                "/api/categorias",
                headers={
                    "Authorization": f"Bearer {registro.json()['access_token']}",
                },
            ).json()
    finally:
        get_settings.cache_clear()

    personalizadas = [c["nombre"] for c in categorias if not c["predefinida"]]
    assert len(categorias) == 11
    assert personalizadas == ["Mascotas", "Gimnasio", "Regalos"]


def test_error_inesperado_responde_500_sin_detalles_internos(cliente):
    def falla():
        raise RuntimeError("detalle interno que no debe salir")

    cliente.app.add_api_route("/api/prueba-error", falla)
    cliente_sin_relanzar = TestClient(cliente.app, raise_server_exceptions=False)

    respuesta = cliente_sin_relanzar.get("/api/prueba-error")

    assert respuesta.status_code == 500
    assert "detalle interno" not in respuesta.text
