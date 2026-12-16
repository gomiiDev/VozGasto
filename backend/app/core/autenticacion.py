"""Primitivas de seguridad y permisos de la aplicación de finanzas personales."""

import hashlib
import secrets
from datetime import timedelta

import jwt
from pwdlib import PasswordHash

from app.core.config import Settings
from app.models.usuario import Sesion, ahora

hash_contrasenas = PasswordHash.recommended()
# Hace un trabajo equivalente cuando el correo no existe.
HASH_FICTICIO = hash_contrasenas.hash(secrets.token_urlsafe(32))
PERMISOS_USUARIO = (
    "cuenta:leer",
    "cuenta:editar",
    "categorias:leer",
    "categorias:escribir",
    "movimientos:leer",
    "movimientos:escribir",
    "presupuesto:leer",
    "presupuesto:escribir",
)


def permisos_para(rol: str) -> tuple[str, ...]:
    return PERMISOS_USUARIO if rol == "USUARIO" else ()


def hash_refresh(token: str) -> str:
    return hashlib.sha256(token.encode()).hexdigest()


def crear_access(sesion: Sesion, settings: Settings) -> str:
    fecha = ahora()
    return jwt.encode(
        {
            "sub": str(sesion.usuario_id),
            "sid": sesion.id,
            "iat": fecha,
            "exp": fecha + timedelta(minutes=settings.access_token_minutos),
            "iss": settings.jwt_emisor,
            "aud": settings.jwt_audiencia,
            "type": "access",
        },
        settings.jwt_secreto.get_secret_value(),
        algorithm="HS256",
    )


def leer_access(token: str, settings: Settings) -> dict:
    return jwt.decode(
        token,
        settings.jwt_secreto.get_secret_value(),
        algorithms=["HS256"],
        issuer=settings.jwt_emisor,
        audience=settings.jwt_audiencia,
        options={"require": ["sub", "sid", "iat", "exp", "iss", "aud", "type"]},
    )
