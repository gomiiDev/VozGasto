"""Exporta el contrato OpenAPI de la API a postman/specs/vozgasto.openapi.json.

Uso, desde backend/:  python -m scripts.exportar_openapi
"""

import json
import os
from pathlib import Path

DESTINO = Path(__file__).resolve().parents[2] / "postman" / "specs" / "vozgasto.openapi.json"


def main() -> None:
    os.environ.setdefault("APP_ENV", "test")
    from app.main import crear_app  # se importa después de fijar el perfil

    DESTINO.parent.mkdir(parents=True, exist_ok=True)
    contenido = json.dumps(crear_app().openapi(), ensure_ascii=False, indent=2) + "\n"
    DESTINO.write_text(contenido, encoding="utf-8", newline="\n")
    print(f"Contrato exportado en {DESTINO}")


if __name__ == "__main__":
    main()
