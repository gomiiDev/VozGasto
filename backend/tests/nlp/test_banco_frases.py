"""RNF6: el intérprete acierta al menos 80 de cada 100 frases del banco."""

import pytest

from scripts.evaluar_frases import META, evaluar, leer_banco, main

FRASES = leer_banco()


@pytest.mark.parametrize("procedencia", ["real", "ejemplo"])
def test_precision_minima_por_procedencia(procedencia):
    frases = [f for f in FRASES if f["procedencia"] == procedencia]
    if not frases:
        pytest.skip(f"Todavía no hay frases de tipo «{procedencia}»")
    resultado = evaluar(frases)
    assert resultado.precision >= META, "\n".join(resultado.fallos)


def test_cada_frase_declara_lo_necesario():
    for frase in FRASES:
        assert frase["procedencia"] in {"real", "ejemplo"}, frase
        assert frase["tipo"] in {"GASTO", "INGRESO"}, frase
        assert "monto" in frase, frase
        assert ("categoria" in frase) == (frase["tipo"] == "GASTO"), frase


def test_no_hay_frases_repetidas():
    textos = [f["texto"].casefold() for f in FRASES]
    assert len(textos) == len(set(textos))


def test_evaluar_explica_los_fallos(capsys):
    resultado = evaluar([{"texto": "gasté 10", "tipo": "INGRESO", "monto": "9"}])
    assert resultado.aciertos == 0
    assert "tipo: GASTO en vez de INGRESO" in resultado.fallos[0]
    assert "monto: 10 en vez de 9" in resultado.fallos[0]
    main()
    assert "Frases de tipo «ejemplo»" in capsys.readouterr().out
