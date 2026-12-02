"""Datos que se cargan al arrancar la aplicación."""

import logging

from sqlalchemy.orm import Session

from app.models.categoria import Categoria
from app.repositories.categoria_repository import CategoriaRepository

logger = logging.getLogger("vozgasto.datos")

# RF7: ocho categorías predefinidas, iguales en todos los entornos.
CATEGORIAS_PREDEFINIDAS = (
    "Alimentación",
    "Transporte",
    "Vivienda",
    "Servicios",
    "Entretenimiento",
    "Salud",
    "Educación",
    "Otros",
)

# Solo perfil dev: tres categorías personalizadas del usuario demo para probar sin escribir datos.
CATEGORIAS_EJEMPLO = ("Mascotas", "Gimnasio", "Regalos")


def cargar_predefinidas(sesion: Session) -> None:
    """Idempotente: solo inserta las predefinidas que falten."""
    repo = CategoriaRepository(sesion)
    for nombre in CATEGORIAS_PREDEFINIDAS:
        if not repo.existe_predefinida(nombre):
            repo.guardar(Categoria(nombre, usuario_id=None, predefinida=True))
    repo.confirmar()


def cargar_datos_ejemplo(sesion: Session, usuario_id: int) -> None:
    """Idempotente: solo inserta las categorías de ejemplo que falten."""
    repo = CategoriaRepository(sesion)
    for nombre in CATEGORIAS_EJEMPLO:
        if not repo.existe_nombre_activo(nombre, usuario_id):
            repo.guardar(Categoria(nombre, usuario_id=usuario_id))
    repo.confirmar()
    logger.debug("Datos de ejemplo cargados para el usuario %s", usuario_id)
