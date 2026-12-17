"""División de una frase en palabras comparables."""

import re
from dataclasses import dataclass

from app.models.categoria import Categoria

# Un número con sus separadores («1.200,50»), el símbolo del dólar o una palabra.
_PATRON = re.compile(r"\$|\d+(?:[.,]\d+)*|[^\W\d_]+")


@dataclass(frozen=True)
class Palabra:
    original: str
    clave: str  # sin tildes ni mayúsculas, para comparar

    @property
    def es_cifra(self) -> bool:
        return self.clave[0].isdigit()


def dividir(texto: str) -> list[Palabra]:
    return [Palabra(p, Categoria.clave(p)) for p in _PATRON.findall(texto)]


def raices(clave: str) -> set[str]:
    """Formas en singular posibles: «buses» se reconoce como «bus» y «taxis» como «taxi»."""
    formas = {clave}
    if len(clave) > 3 and clave.endswith("s"):
        formas.add(clave[:-1])
        if clave.endswith("es"):
            formas.add(clave[:-2])
    return formas


def buscar_expresion(palabras: list[Palabra], expresion: str) -> int | None:
    """Posición donde empieza la expresión (una o varias palabras), o None."""
    buscadas = [raices(p) for p in expresion.split()]
    for inicio in range(len(palabras) - len(buscadas) + 1):
        tramo = palabras[inicio : inicio + len(buscadas)]
        if all(
            raices(palabra.clave) & formas for palabra, formas in zip(tramo, buscadas, strict=True)
        ):
            return inicio
    return None
