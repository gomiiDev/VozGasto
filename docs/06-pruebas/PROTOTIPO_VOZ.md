# Prototipo de voz

Tarea T7 (#27). Riesgos: R7 (frases ambiguas) y R9 (servicio de voz).

> **Estado:** el intérprete funciona con las 9 frases de ejemplo de nuestros documentos. **Faltan las 30 frases reales**, así que todavía no hay una medida válida de RNF6.

## Qué se prueba

1. El reconocedor del celular convierte la voz en texto.
2. El intérprete del servidor (`backend/app/nlp/`) saca del texto el tipo, el monto, la fecha y la categoría o la fuente.

El intérprete usa reglas y un vocabulario propio, sin inteligencia artificial externa: no tiene costo, da siempre el mismo resultado y no envía datos a terceros.

## Cómo recoger las frases

Cada integrante aporta 10: 7 gastos y 3 ingresos, dichos con naturalidad. Pueden ser de familiares.

1. Abrir una nota en el celular y dictar la frase con el micrófono del teclado.
2. Copiar el texto **tal como salió**, aunque tenga errores.
3. Agregarla a `backend/tests/nlp/banco_frases.json` con `"procedencia": "real"`.

No incluir nombres de personas ni datos privados: el repositorio es público.

```json
{
  "dicho": "gasté cinco con veinte en el bus",
  "texto": "gasté 5 con 20 en el bus",
  "tipo": "GASTO",
  "monto": "5.20",
  "categoria": "Transporte",
  "fecha": "hoy",
  "procedencia": "real",
  "origen": "Integrante y modelo del celular"
}
```

- `texto` es lo que escribió el celular; `dicho`, lo que dijo la persona.
- Un ingreso lleva `fuente` en lugar de `categoria`. Una frase sin monto lleva `"monto": null`.
- `fecha` es `hoy` o `ayer`.

## Cómo medir

Desde `backend/`:

```bash
python -m scripts.evaluar_frases
```

Una frase acierta si coinciden todos los datos de su caso. La meta es 80 de 100 (RNF6), y `pytest` falla si las frases reales bajan del 80 %.

Para que la medida sea honesta, primero se anota el resultado de las frases nuevas y después se ajustan las reglas.

## Resultados

| Frases | Cantidad | Aciertos | Fecha |
|---|---|---|---|
| Ejemplo (de los documentos) | 9 | 9 | 2026-12-16 |
| Reales, antes de ajustar | Pendiente | Pendiente | — |
| Reales, después de ajustar | Pendiente | Pendiente | — |

Las frases de ejemplo no miden la precisión: son las que se usaron para escribir las reglas.

## Decisiones

| Caso | Qué propone |
|---|---|
| Frase sin categoría («gasté 10») | Otros (D2) |
| «El lunes», «anteayer», «mañana» o «15 de diciembre» | Hoy, con un aviso para revisar la fecha. Solo se interpretan «hoy» y «ayer» (D3) |
| «1.200» | 1200: un separador seguido de tres cifras es de miles |
| «Cinco con veinte», «un dólar cincuenta» | 5,20 y 1,50 |
| «Compré 2 pizzas por 15» | 15: el 2 es una cantidad |
| Categoría propia y predefinida en la misma frase | La propia |
