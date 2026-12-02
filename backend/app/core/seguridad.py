"""Cabeceras de seguridad básicas para todas las respuestas."""

from fastapi import FastAPI, Request


def agregar_cabeceras_seguridad(app: FastAPI) -> None:
    @app.middleware("http")
    async def cabeceras(request: Request, call_next):
        respuesta = await call_next(request)
        respuesta.headers["X-Content-Type-Options"] = "nosniff"
        respuesta.headers["X-Frame-Options"] = "DENY"
        respuesta.headers["Referrer-Policy"] = "no-referrer"
        return respuesta
