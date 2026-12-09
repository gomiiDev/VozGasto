"""Configuración por perfiles (dev, test, prod).

El perfil se elige con la variable de entorno APP_ENV (por defecto, dev). Se cargan, en orden:
env/base.env, env/<perfil>.env, un .env local opcional y, al final, las variables de entorno
reales, que siempre ganan. Así el código es el mismo en todos los entornos y solo cambia la
configuración.
"""

import os
import secrets
from functools import lru_cache
from pathlib import Path
from typing import Literal

from pydantic import Field, SecretStr, model_validator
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
    jwt_secreto: SecretStr = Field(default_factory=lambda: SecretStr(secrets.token_urlsafe(48)))
    jwt_emisor: str = "vozgasto"
    jwt_audiencia: str = "vozgasto-mobile"
    access_token_minutos: int = Field(default=15, ge=1, le=60)
    refresh_token_dias: int = Field(default=7, ge=1, le=30)
    crear_tablas_auto: bool = True

    @model_validator(mode="after")
    def validar_produccion(self):
        if self.app_env == "prod":
            if "jwt_secreto" not in self.model_fields_set:
                raise ValueError("JWT_SECRETO es obligatorio en prod")
            if len(self.jwt_secreto.get_secret_value()) < 32:
                raise ValueError("JWT_SECRETO debe tener al menos 32 caracteres")
            if self.crear_tablas_auto:
                raise ValueError("En prod use migraciones y CREAR_TABLAS_AUTO=false")
        return self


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
