"""Dependencias compartidas por los controladores."""

from collections.abc import Iterator
from typing import Annotated

import jwt
from fastapi import Depends, HTTPException, Request
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from app.core.autenticacion import leer_access, permisos_para
from app.core.config import Settings
from app.core.database import sesion_por_peticion
from app.models.usuario import Sesion, Usuario
from app.repositories.categoria_repository import CategoriaRepository
from app.repositories.limite_repository import LimiteRepository
from app.repositories.movimiento_repository import MovimientoRepository
from app.repositories.usuario_repository import UsuarioRepository
from app.services.auth_service import AuthService, no_autorizado, vigente
from app.services.categoria_service import CategoriaService
from app.services.movimiento_service import MovimientoService
from app.services.presupuesto_service import PresupuestoService
from app.services.voz_service import VozService

bearer = HTTPBearer(auto_error=False)


def obtener_settings(request: Request) -> Settings:
    return request.app.state.settings


def obtener_sesion(request: Request) -> Iterator[Session]:
    yield from sesion_por_peticion(request.app.state.fabrica_sesiones)


def obtener_auth_service(
    sesion: Annotated[Session, Depends(obtener_sesion)],
    settings: Annotated[Settings, Depends(obtener_settings)],
) -> AuthService:
    return AuthService(UsuarioRepository(sesion), settings)


def obtener_contexto(
    credenciales: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer)],
    servicio: Annotated[AuthService, Depends(obtener_auth_service)],
) -> tuple[Usuario, Sesion]:
    if not credenciales:
        raise no_autorizado()
    try:
        contenido = leer_access(credenciales.credentials, servicio.settings)
        if contenido["type"] != "access":
            raise no_autorizado()
        sesion = servicio.repo.sesion_por_id(contenido["sid"])
        usuario = servicio.repo.por_id(int(contenido["sub"]))
    except (jwt.InvalidTokenError, ValueError, TypeError, KeyError) as ex:
        raise no_autorizado() from ex
    if (
        not sesion
        or not usuario
        or not usuario.activo
        or not vigente(sesion.expira_en)
        or sesion.usuario_id != usuario.id
    ):
        raise no_autorizado()
    return usuario, sesion


def exigir_permiso(permiso: str):
    def verificar(
        contexto: Annotated[tuple[Usuario, Sesion], Depends(obtener_contexto)],
    ) -> Usuario:
        usuario, _ = contexto
        if permiso not in permisos_para(usuario.rol):
            raise HTTPException(403, "No tienes permiso para realizar esta operación")
        return usuario

    return verificar


def obtener_categoria_service(
    sesion: Annotated[Session, Depends(obtener_sesion)],
    usuario: Annotated[Usuario, Depends(exigir_permiso("categorias:leer"))],
) -> CategoriaService:
    return CategoriaService(
        CategoriaRepository(sesion),
        usuario.id,
        movimientos=MovimientoRepository(sesion),
        limites=LimiteRepository(sesion),
    )


def obtener_movimiento_service(
    sesion: Annotated[Session, Depends(obtener_sesion)],
    usuario: Annotated[Usuario, Depends(exigir_permiso("movimientos:leer"))],
) -> MovimientoService:
    return MovimientoService(MovimientoRepository(sesion), CategoriaRepository(sesion), usuario.id)


def obtener_presupuesto_service(
    sesion: Annotated[Session, Depends(obtener_sesion)],
    usuario: Annotated[Usuario, Depends(exigir_permiso("presupuesto:leer"))],
) -> PresupuestoService:
    return PresupuestoService(
        MovimientoRepository(sesion),
        LimiteRepository(sesion),
        CategoriaRepository(sesion),
        usuario.id,
    )


def obtener_voz_service(
    sesion: Annotated[Session, Depends(obtener_sesion)],
    usuario: Annotated[Usuario, Depends(exigir_permiso("movimientos:escribir"))],
) -> VozService:
    return VozService(CategoriaRepository(sesion), usuario.id)
