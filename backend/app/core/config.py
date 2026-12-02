"""Configuración por perfiles (dev, test, prod).

El perfil se elige con la variable de entorno APP_ENV (por defecto, dev). Se cargan, en orden:
env/base.env, env/<perfil>.env, un .env local opcional y, al final, las variables de entorno
reales, que siempre ganan. Así el código es el mismo en todos los entornos y solo cambia la
configuración.
"""

import os
from functools import lru_cache
from pathlib import Path
from typing import Literal

from pydantic import Field, SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict

DIRECTORIO_BACKEND = Path(__file__).resolve().parents[2]
DIRECTORIO_PERFILES = DIRECTORIO_BACKEND / "env"
PERFILES_VALIDOS = ("dev", "test", "prod")

Perfil = Literal["dev", "test", "prod"]


class Settings(BaseSettings):
    model_config = SettingsConfigDict(extra="ignore", case_sensitive=False)

    app_env: Perfil = "dev"
    app_nombre: str = "vozgasto"
    database_url: SecretStr = Field(description="URL de conexión; en prod llega por entorno")
    docs_habilitada: bool = False
    cargar_datos_ejemplo: bool = False
    nivel_log: str = "INFO"
    # Hasta que exista el inicio de sesión con JWT (HU2, CU02), todas las operaciones
    # se hacen en nombre de este usuario. Ver docs/proceso/DECISIONES.md.
    usuario_demo_id: int = Field(default=1, gt=0)


def _perfil_activo() -> str:
    perfil = os.getenv("APP_ENV", "dev").strip().lower()
    if perfil not in PERFILES_VALIDOS:
        raise ValueError(f"APP_ENV debe ser uno de {PERFILES_VALIDOS}; se recibió '{perfil}'")
    return perfil


@lru_cache
def get_settings() -> Settings:
    perfil = _perfil_activo()
    archivos = (
        DIRECTORIO_PERFILES / "base.env",
        DIRECTORIO_PERFILES / f"{perfil}.env",
        DIRECTORIO_BACKEND / ".env",
    )
    return Settings(_env_file=archivos, app_env=perfil)
