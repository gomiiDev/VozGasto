"""Excepciones propias del dominio."""


class RecursoNoEncontradoError(Exception):
    """El recurso no existe o pertenece a otro usuario (RN6: no se revela cuál de los dos)."""


class ReglaNegocioError(Exception):
    """La operación viola una regla de negocio del proyecto."""
