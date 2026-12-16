"""Pruebas de los perfiles de configuración."""

import pytest
from pydantic import ValidationError

from app.core.config import get_settings


@pytest.fixture(autouse=True)
def limpiar_cache(monkeypatch):
    monkeypatch.delenv("DATABASE_URL", raising=False)
    get_settings.cache_clear()
    yield
    get_settings.cache_clear()


def test_perfil_dev_carga_datos_de_ejemplo(monkeypatch):
    monkeypatch.setenv("APP_ENV", "dev")

    settings = get_settings()

    assert settings.app_env == "dev"
    assert settings.cargar_datos_ejemplo is True
    assert settings.docs_habilitada is True


def test_perfil_prod_exige_database_url_por_entorno(monkeypatch):
    monkeypatch.setenv("APP_ENV", "prod")

    with pytest.raises(ValidationError):
        get_settings()


def test_perfil_prod_toma_la_url_del_entorno_y_oculta_la_documentacion(monkeypatch):
    monkeypatch.setenv("APP_ENV", "prod")
    monkeypatch.setenv("DATABASE_URL", "postgresql+psycopg://u:p@db:5432/vozgasto")
    monkeypatch.setenv("JWT_SECRETO", "x" * 48)

    settings = get_settings()

    assert settings.docs_habilitada is False
    assert settings.cargar_datos_ejemplo is False
    assert "p@db" not in repr(settings)  # la URL con la contraseña no se imprime en logs


def test_perfil_desconocido_falla(monkeypatch):
    monkeypatch.setenv("APP_ENV", "qa")

    with pytest.raises(ValueError, match="APP_ENV"):
        get_settings()
