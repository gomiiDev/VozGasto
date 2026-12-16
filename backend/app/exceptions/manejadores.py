"""Traduce las excepciones a respuestas HTTP con el formato Problem Details (RFC 9457)."""

import logging
from http import HTTPStatus

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from starlette.exceptions import HTTPException as StarletteHTTPException

from app.exceptions.errores import RecursoNoEncontradoError, ReglaNegocioError

logger = logging.getLogger("vozgasto.errores")
TIPO_CONTENIDO_PROBLEMA = "application/problem+json"


def problema(estado: HTTPStatus, detalle: str, request: Request, **extra: object) -> JSONResponse:
    cuerpo = {
        "type": "about:blank",
        "title": estado.phrase,
        "status": estado.value,
        "detail": detalle,
        "instance": request.url.path,
        **extra,
    }
    return JSONResponse(cuerpo, status_code=estado.value, media_type=TIPO_CONTENIDO_PROBLEMA)


def _campo(ubicacion: tuple) -> str:
    return ".".join(str(parte) for parte in ubicacion if parte != "body")


def registrar_manejadores(app: FastAPI) -> None:
    @app.exception_handler(RecursoNoEncontradoError)
    async def no_encontrado(request: Request, ex: RecursoNoEncontradoError) -> JSONResponse:
        return problema(HTTPStatus.NOT_FOUND, str(ex), request)

    @app.exception_handler(ReglaNegocioError)
    async def regla_negocio(request: Request, ex: ReglaNegocioError) -> JSONResponse:
        return problema(HTTPStatus.CONFLICT, str(ex), request)

    @app.exception_handler(RequestValidationError)
    async def datos_invalidos(request: Request, ex: RequestValidationError) -> JSONResponse:
        # FastAPI responde 422 por defecto; el contrato del proyecto usa 400 para datos inválidos.
        errores = [{"campo": _campo(e["loc"]), "mensaje": e["msg"]} for e in ex.errors()]
        return problema(
            HTTPStatus.BAD_REQUEST, "Los datos enviados no son válidos", request, errores=errores
        )

    @app.exception_handler(StarletteHTTPException)
    async def error_http(request: Request, ex: StarletteHTTPException) -> JSONResponse:
        # Errores del propio framework (ruta inexistente, método no permitido, JSON mal
        # formado) con el mismo formato que el resto de la API.
        estado = HTTPStatus(ex.status_code)
        detalle = ex.detail if isinstance(ex.detail, str) else estado.description
        respuesta = problema(estado, detalle, request)
        respuesta.headers.update(ex.headers or {})
        return respuesta

    @app.exception_handler(Exception)
    async def error_inesperado(request: Request, ex: Exception) -> JSONResponse:
        # El detalle queda en el log del servidor y nunca se envía al cliente.
        logger.exception("Error no controlado en %s %s", request.method, request.url.path)
        return problema(HTTPStatus.INTERNAL_SERVER_ERROR, "Ocurrió un error inesperado", request)
