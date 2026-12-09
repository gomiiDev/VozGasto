"""El contrato exportado para Postman debe coincidir con las rutas reales de la API."""

import json
from pathlib import Path

from app.main import crear_app

RUTA_CONTRATO = Path(__file__).resolve().parents[3] / "postman" / "specs" / "vozgasto.openapi.json"


def test_contrato_openapi_exportado_esta_actualizado():
    assert RUTA_CONTRATO.exists(), "Ejecuta: python -m scripts.exportar_openapi"
    exportado = json.loads(RUTA_CONTRATO.read_text(encoding="utf-8"))
    assert exportado == crear_app().openapi(), "Contrato desactualizado: vuelve a exportarlo"
