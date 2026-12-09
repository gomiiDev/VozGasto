"""Contrato de cuentas; rechaza asignaciones de rol, permisos o propietario."""

from typing import Annotated, Literal

from pydantic import BaseModel, ConfigDict, EmailStr, Field, StringConstraints, field_validator

from app.core.autenticacion import permisos_para
from app.models.usuario import Usuario

Nombre = Annotated[str, StringConstraints(strip_whitespace=True, min_length=2, max_length=80)]
Contrasena = Annotated[str, StringConstraints(min_length=8, max_length=128)]


class Entrada(BaseModel):
    model_config = ConfigDict(extra="forbid")


class LoginRequest(Entrada):
    correo: EmailStr = Field(max_length=254)
    contrasena: str = Field(min_length=1, max_length=128)

    @field_validator("correo", mode="after")
    @classmethod
    def normalizar_correo(cls, valor: str) -> str:
        return valor.casefold()


class RegistroRequest(LoginRequest):
    nombre: Nombre
    contrasena: Contrasena


class PerfilRequest(Entrada):
    nombre: Nombre


class ContrasenaRequest(Entrada):
    contrasena_actual: str = Field(min_length=1, max_length=128)
    contrasena_nueva: Contrasena


class RefreshRequest(Entrada):
    refresh_token: str = Field(min_length=32, max_length=200)


class UsuarioResponse(BaseModel):
    id: int
    nombre: str
    correo: str
    rol: str
    permisos: list[str]

    @classmethod
    def desde(cls, usuario: Usuario):
        return cls(
            id=usuario.id,
            nombre=usuario.nombre,
            correo=usuario.correo,
            rol=usuario.rol,
            permisos=list(permisos_para(usuario.rol)),
        )


class PermisosResponse(BaseModel):
    rol: str
    permisos: list[str]


class SesionResponse(BaseModel):
    access_token: str
    refresh_token: str
    token_type: Literal["bearer"] = "bearer"  # noqa: S105 (tipo de autenticación, no secreto)
    expires_in: int
    usuario: UsuarioResponse
