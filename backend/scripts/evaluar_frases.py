"""Mide el intérprete con el banco de frases (RNF6: 80 de 100 en tipo, monto y categoría).

Uso, desde backend/:  python -m scripts.evaluar_frases
"""

import json
from dataclasses import dataclass, field
from datetime import date, timedelta
from decimal import Decimal
from pathlib import Path

from app.core.datos_iniciales import CATEGORIAS_PREDEFINIDAS
from app.models.categoria import Categoria
from app.nlp.extractor import interpretar

BANCO = Path(__file__).resolve().parents[1] / "tests" / "nlp" / "banco_frases.json"
META = 0.8
HOY = date(2026, 12, 16)


@dataclass
class Resultado:
    total: int = 0
    aciertos: int = 0
    fallos: list[str] = field(default_factory=list)

    @property
    def precision(self) -> float:
        return self.aciertos / self.total if self.total else 0.0


def leer_banco() -> list[dict]:
    return json.loads(BANCO.read_text(encoding="utf-8"))


def evaluar(frases: list[dict]) -> Resultado:
    """Una frase acierta si coinciden todos los datos que su caso declara."""
    categorias = [Categoria(n, None, predefinida=True) for n in CATEGORIAS_PREDEFINIDAS]
    resultado = Resultado(total=len(frases))
    for frase in frases:
        leido = interpretar(frase["texto"], categorias, HOY)
        obtenido = {
            "tipo": leido.tipo.value,
            "monto": leido.monto,
            "categoria": leido.categoria.nombre if leido.categoria else None,
            "fuente": leido.fuente,
            "fecha": leido.fecha,
        }
        esperado = {clave: frase[clave] for clave in obtenido if clave in frase}
        if esperado["monto"] is not None:
            esperado["monto"] = Decimal(esperado["monto"])
        if "fecha" in esperado:
            esperado["fecha"] = HOY - timedelta(days=esperado["fecha"] == "ayer")
        distintos = [c for c, valor in esperado.items() if obtenido[c] != valor]
        if distintos:
            detalle = "; ".join(f"{c}: {obtenido[c]} en vez de {esperado[c]}" for c in distintos)
            resultado.fallos.append(f"«{frase['texto']}» -> {detalle}")
        else:
            resultado.aciertos += 1
    return resultado


def main() -> None:
    frases = leer_banco()
    for procedencia in ("real", "ejemplo"):
        resultado = evaluar([f for f in frases if f["procedencia"] == procedencia])
        if not resultado.total:
            print(f"Frases de tipo «{procedencia}»: ninguna todavía")
            continue
        print(
            f"Frases de tipo «{procedencia}»: {resultado.aciertos} de {resultado.total} "
            f"({resultado.precision:.0%}; meta {META:.0%})"
        )
        for fallo in resultado.fallos:
            print(f"  - {fallo}")


if __name__ == "__main__":
    main()
