"""Palabras que el intérprete reconoce. Se escriben sin tildes y en minúsculas.

Para que entienda una palabra nueva basta con agregarla aquí, junto con su caso en el banco de
frases (tests/nlp/banco_frases.json).
"""

VERBOS_INGRESO = (
    *("me pagaron", "me pago", "me depositaron", "me deposito", "me transfirieron"),
    *("me transfirio", "me dieron", "me dio", "me regalaron", "me regalo", "me ingresaron"),
    *("me llego", "me cayo", "me enviaron", "me mandaron", "me devolvieron"),
    *("recibi", "recibimos", "cobre", "cobramos", "gane", "ganamos", "vendi", "vendimos"),
    *("ingresaron", "ingreso de", "ingreso"),
)

VERBOS_GASTO = (
    *("me gaste", "gaste", "gastamos", "gasto de", "gasto"),
    *("pague", "pagamos", "pago", "compre", "compramos", "me compre"),
    *("me costo", "me costaron", "costo", "me cobraron", "me cobro", "me salio"),
    *("inverti", "done", "preste", "di", "deposite", "transferi", "recargue"),
)

# También indican un gasto y, además, en qué fue.
VERBOS_COMIDA = ("almorce", "almorzamos", "cene", "cenamos", "desayune", "desayunamos", "comi")

# Sin verbo («sueldo 450»), estas palabras indican un ingreso.
NOMBRES_INGRESO = ("sueldo", "salario", "quincena", "beca", "mesada", "honorarios", "aguinaldo")

SINONIMOS = {
    "Alimentación": (
        *("comida", "almuerzo", "desayuno", "cena", "merienda", "snack", "cafe", "cafeteria"),
        *("restaurante", "supermercado", "mercado", "tienda", "pan", "panaderia", "pizza"),
        *("hamburguesa", "pollo", "carne", "fruta", "verdura", "leche", "huevo", "arroz"),
        *("helado", "jugo", "cola", "gaseosa", "agua embotellada", "golosina", "galleta"),
        *("empanada", "encebollado", "ceviche", "salchipapa", "vivere", "comestible"),
        *VERBOS_COMIDA,
    ),
    "Transporte": (
        *("bus", "buseta", "pasaje", "taxi", "uber", "cabify", "indrive", "metro", "metrovia"),
        *("trole", "trolebus", "ecovia", "gasolina", "combustible", "diesel", "parqueadero"),
        *("parqueo", "estacionamiento", "peaje", "transporte", "carrera", "moto", "bicicleta"),
        *("llanta", "mecanico", "vuelo"),
    ),
    "Vivienda": (
        *("arriendo", "alquiler", "renta", "hipoteca", "condominio", "alicuota", "casa"),
        *("departamento", "mueble", "colchon", "cocina", "refrigeradora", "pintura"),
    ),
    "Servicios": (
        *("luz", "electricidad", "agua", "internet", "telefono", "celular", "recarga", "saldo"),
        *("plan de celular", "plan de datos", "cable", "planilla", "gas", "tanque de gas"),
    ),
    "Entretenimiento": (
        *("cine", "pelicula", "concierto", "fiesta", "discoteca", "bar", "cerveza", "juego"),
        *("videojuego", "netflix", "spotify", "streaming", "paseo", "viaje", "teatro"),
        *("partido", "entrada", "karaoke", "bolos"),
    ),
    "Salud": (
        *("farmacia", "medicina", "medicamento", "remedio", "pastilla", "doctor", "doctora"),
        *("medico", "dentista", "odontologo", "hospital", "clinica", "consulta", "examen medico"),
        *("vitamina", "lentes", "terapia", "vacuna"),
    ),
    "Educación": (
        *("universidad", "colegio", "escuela", "matricula", "pension", "curso", "libro"),
        *("cuaderno", "copia", "impresion", "utiles", "esfero", "papeleria", "clase"),
        *("tutoria", "semestre"),
    ),
}

CATEGORIA_POR_DEFECTO = "Otros"

# En v1.0 solo se interpretan «hoy» y «ayer» (duda D3 de la Tarea 2).
AYER = ("ayer", "anoche")
DIAS_DE_LA_SEMANA = ("lunes", "martes", "miercoles", "jueves", "viernes", "sabado", "domingo")
MESES = (
    *("enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto"),
    *("septiembre", "octubre", "noviembre", "diciembre"),
)

# Palabras que no aportan nada al inicio o al final de una descripción.
RELLENO = {
    *("a", "al", "con", "como", "de", "del", "e", "el", "en", "la", "las", "lo", "los", "me"),
    *("mi", "mis", "para", "por", "que", "se", "su", "un", "una", "uno", "unas", "unos", "y"),
    *("hoy", "ayer", "anoche", "fue", "fueron", "total"),
}
