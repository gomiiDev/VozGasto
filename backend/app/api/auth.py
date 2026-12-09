"""API de autenticación y cuenta personal."""

from typing import Annotated

from fastapi import APIRouter, Depends, Response

from app.api.dependencias import exigir_permiso, obtener_auth_service, obtener_contexto
from app.models.usuario import Sesion, Usuario
from app.schemas.auth import (
    ContrasenaRequest,
    LoginRequest,
    PerfilRequest,
    PermisosResponse,
    RefreshRequest,
    RegistroRequest,
    SesionResponse,
    UsuarioResponse,
)
from app.services.auth_service import AuthService

router = APIRouter(prefix="/api/auth", tags=["Autenticación"])
Servicio = Annotated[AuthService, Depends(obtener_auth_service)]
Cuenta = Annotated[Usuario, Depends(exigir_permiso("cuenta:leer"))]
CuentaEditable = Annotated[Usuario, Depends(exigir_permiso("cuenta:editar"))]
Contexto = Annotated[tuple[Usuario, Sesion], Depends(obtener_contexto)]


@router.post("/registro", status_code=201, response_model=SesionResponse)
def registrar(datos: RegistroRequest, servicio: Servicio):
    return servicio.registrar(datos)


@router.post("/login", response_model=SesionResponse)
def login(datos: LoginRequest, servicio: Servicio):
    return servicio.login(datos)


@router.post("/refresh", response_model=SesionResponse)
def renovar(datos: RefreshRequest, servicio: Servicio):
    return servicio.renovar(datos.refresh_token)


@router.post("/logout", status_code=204)
def salir(contexto: Contexto, servicio: Servicio):
    _, sesion = contexto
    servicio.cerrar_sesion(sesion)
    return Response(status_code=204)


@router.get("/me", response_model=UsuarioResponse)
def perfil(usuario: Cuenta):
    return UsuarioResponse.desde(usuario)


@router.patch("/me", response_model=UsuarioResponse)
def actualizar_perfil(datos: PerfilRequest, usuario: CuentaEditable, servicio: Servicio):
    return servicio.actualizar_perfil(usuario, datos.nombre)


@router.put("/contrasena", status_code=204)
def cambiar_contrasena(datos: ContrasenaRequest, usuario: CuentaEditable, servicio: Servicio):
    servicio.cambiar_contrasena(usuario, datos.contrasena_actual, datos.contrasena_nueva)
    return Response(status_code=204)


@router.get("/permisos", response_model=PermisosResponse)
def permisos(usuario: Cuenta):
    datos = UsuarioResponse.desde(usuario)
    return PermisosResponse(rol=datos.rol, permisos=datos.permisos)
