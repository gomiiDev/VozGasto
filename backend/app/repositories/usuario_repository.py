"""Persistencia de cuentas y sesiones con rotación atómica de refresh tokens."""

from datetime import datetime

from sqlalchemy import delete, select, update
from sqlalchemy.orm import Session

from app.models.usuario import Sesion, Usuario


class UsuarioRepository:
    def __init__(self, sesion: Session):
        self.sesion = sesion

    def por_correo(self, correo: str) -> Usuario | None:
        return self.sesion.scalar(select(Usuario).where(Usuario.correo == correo))

    def por_id(self, usuario_id: int) -> Usuario | None:
        return self.sesion.get(Usuario, usuario_id)

    def guardar(self, objeto):
        self.sesion.add(objeto)
        self.sesion.flush()
        return objeto

    def sesion_por_id(self, sesion_id: str) -> Sesion | None:
        return self.sesion.get(Sesion, sesion_id)

    def sesion_por_hash(self, resumen: str) -> Sesion | None:
        return self.sesion.scalar(select(Sesion).where(Sesion.refresh_hash == resumen))

    def rotar(self, sesion_id: str, anterior: str, nuevo: str, fecha: datetime) -> bool:
        resultado = self.sesion.execute(
            update(Sesion)
            .where(
                Sesion.id == sesion_id,
                Sesion.refresh_hash == anterior,
                Sesion.expira_en > fecha,
            )
            .values(refresh_hash=nuevo)
            .execution_options(synchronize_session=False)
        )
        return resultado.rowcount == 1

    def revocar(self, sesion_id: str):
        self.sesion.execute(delete(Sesion).where(Sesion.id == sesion_id))

    def revocar_todas(self, usuario_id: int):
        self.sesion.execute(delete(Sesion).where(Sesion.usuario_id == usuario_id))

    def purgar_expiradas(self, fecha: datetime):
        self.sesion.execute(delete(Sesion).where(Sesion.expira_en <= fecha))

    def confirmar(self):
        self.sesion.commit()
