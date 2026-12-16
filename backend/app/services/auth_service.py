"""Registro, autenticación y revocación. La identidad sale siempre del servidor."""

import secrets
import uuid
from datetime import UTC, datetime, timedelta

from fastapi import HTTPException
from sqlalchemy.exc import IntegrityError

from app.core.autenticacion import HASH_FICTICIO, crear_access, hash_contrasenas, hash_refresh
from app.core.config import Settings
from app.core.datos_iniciales import cargar_datos_ejemplo
from app.exceptions.errores import ReglaNegocioError
from app.models.usuario import Sesion, Usuario, ahora
from app.repositories.usuario_repository import UsuarioRepository
from app.schemas.auth import LoginRequest, RegistroRequest, SesionResponse, UsuarioResponse

ERROR_LOGIN = "Correo o contraseña incorrectos"


def no_autorizado(detalle="La sesión no es válida o ha expirado") -> HTTPException:
    return HTTPException(401, detalle, headers={"WWW-Authenticate": "Bearer"})


def vigente(fecha: datetime) -> bool:
    """Indica si una fecha límite aún no llega.

    SQLite devuelve fechas sin zona (se guardaron en UTC) y PostgreSQL las devuelve con la
    zona de la conexión, que puede no ser UTC: se normalizan antes de comparar.
    """
    limite = fecha.replace(tzinfo=UTC) if fecha.tzinfo is None else fecha.astimezone(UTC)
    return limite > ahora()


class AuthService:
    def __init__(self, repo: UsuarioRepository, settings: Settings):
        self.repo = repo
        self.settings = settings

    def registrar(self, datos: RegistroRequest) -> SesionResponse:
        if self.repo.por_correo(str(datos.correo)):
            raise ReglaNegocioError("Este correo ya tiene una cuenta")
        usuario = Usuario(
            nombre=datos.nombre,
            correo=str(datos.correo),
            contrasena_hash=hash_contrasenas.hash(datos.contrasena),
            rol="USUARIO",
        )
        try:
            self.repo.guardar(usuario)
        except IntegrityError as ex:
            self.repo.sesion.rollback()
            raise ReglaNegocioError("Este correo ya tiene una cuenta") from ex
        respuesta = self._nueva_sesion(usuario)
        self.repo.confirmar()
        if self.settings.cargar_datos_ejemplo:
            cargar_datos_ejemplo(self.repo.sesion, usuario.id)
        return respuesta

    def login(self, datos: LoginRequest) -> SesionResponse:
        usuario = self.repo.por_correo(str(datos.correo))
        correcta = hash_contrasenas.verify(
            datos.contrasena,
            usuario.contrasena_hash if usuario else HASH_FICTICIO,
        )
        bloqueado = usuario and usuario.bloqueado_hasta and vigente(usuario.bloqueado_hasta)
        if not usuario or not correcta or not usuario.activo or bloqueado:
            if usuario and not bloqueado:
                usuario.intentos_fallidos += 1
                if usuario.intentos_fallidos >= 5:
                    usuario.bloqueado_hasta = ahora() + timedelta(minutes=5)
                    usuario.intentos_fallidos = 0
                self.repo.confirmar()
            raise no_autorizado(ERROR_LOGIN)
        usuario.intentos_fallidos = 0
        usuario.bloqueado_hasta = None
        self.repo.purgar_expiradas(ahora())
        respuesta = self._nueva_sesion(usuario)
        self.repo.confirmar()
        return respuesta

    def renovar(self, refresh_token: str) -> SesionResponse:
        anterior = hash_refresh(refresh_token)
        sesion = self.repo.sesion_por_hash(anterior)
        usuario = self.repo.por_id(sesion.usuario_id) if sesion else None
        if not sesion or not vigente(sesion.expira_en) or not usuario or not usuario.activo:
            raise no_autorizado()
        nuevo = secrets.token_urlsafe(48)
        if not self.repo.rotar(sesion.id, anterior, hash_refresh(nuevo), ahora()):
            raise no_autorizado()
        respuesta = self._respuesta(sesion, usuario, nuevo)
        self.repo.confirmar()
        return respuesta

    def cerrar_sesion(self, sesion: Sesion) -> None:
        """Revoca la sesión actual: su refresh token y su access token dejan de servir."""
        self.repo.revocar(sesion.id)
        self.repo.confirmar()

    def actualizar_perfil(self, usuario: Usuario, nombre: str) -> UsuarioResponse:
        usuario.nombre = nombre
        self.repo.confirmar()
        return UsuarioResponse.desde(usuario)

    def cambiar_contrasena(self, usuario: Usuario, actual: str, nueva: str) -> None:
        if not hash_contrasenas.verify(actual, usuario.contrasena_hash):
            raise no_autorizado("La contraseña actual es incorrecta")
        if actual == nueva:
            raise ReglaNegocioError("La nueva contraseña debe ser diferente")
        usuario.contrasena_hash = hash_contrasenas.hash(nueva)
        self.repo.revocar_todas(usuario.id)
        self.repo.confirmar()

    def _nueva_sesion(self, usuario: Usuario) -> SesionResponse:
        token = secrets.token_urlsafe(48)
        sesion = self.repo.guardar(
            Sesion(
                id=str(uuid.uuid4()),
                usuario_id=usuario.id,
                refresh_hash=hash_refresh(token),
                expira_en=ahora() + timedelta(days=self.settings.refresh_token_dias),
            )
        )
        return self._respuesta(sesion, usuario, token)

    def _respuesta(self, sesion: Sesion, usuario: Usuario, refresh: str) -> SesionResponse:
        return SesionResponse(
            access_token=crear_access(sesion, self.settings),
            refresh_token=refresh,
            expires_in=self.settings.access_token_minutos * 60,
            usuario=UsuarioResponse.desde(usuario),
        )
