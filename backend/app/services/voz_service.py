"""Interpretación de una frase dictada (CU11; RF10, RN3, RN6)."""

from datetime import UTC, date, datetime, timedelta

from app.exceptions.errores import ReglaNegocioError
from app.models.categoria import EstadoCategoria
from app.nlp.extractor import interpretar
from app.repositories.categoria_repository import CategoriaRepository
from app.schemas.voz import FraseRequest, PropuestaResponse

MENSAJE_FECHA_LOCAL = "La fecha del teléfono no es correcta. Revísala e inténtalo de nuevo"


class VozService:
    def __init__(self, categorias: CategoriaRepository, usuario_id: int) -> None:
        self._categorias = categorias
        self._usuario_id = usuario_id

    def interpretar(self, datos: FraseRequest) -> PropuestaResponse:
        """Devuelve una propuesta. No guarda nada ni deja la frase en los registros."""
        self._validar_fecha_local(datos.fecha_local)
        # RN6: solo las predefinidas y las propias, y solo las que siguen activas.
        activas = self._categorias.listar(self._usuario_id, EstadoCategoria.ACTIVA)
        leido = interpretar(datos.texto, activas, datos.fecha_local)
        return PropuestaResponse.desde(datos.texto, leido)

    @staticmethod
    def _validar_fecha_local(fecha_local: date) -> None:
        # Entre dos zonas horarias nunca hay más de un día de diferencia.
        if abs(fecha_local - datetime.now(UTC).date()) > timedelta(days=1):
            raise ReglaNegocioError(MENSAJE_FECHA_LOCAL)
