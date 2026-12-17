# Voz Gasto: avance funcional (movimientos, presupuesto y límites)

Este documento resume todo lo que hace Voz Gasto hasta ahora, para la exposición del
avance. Explica qué puede hacer la persona usuaria, qué reglas cumple el sistema,
cómo está construido y cómo hacer la demostración.

| | |
|---|---|
| Rama | `feature/vistas-pendientes` (aún sin subir) |
| Backend | FastAPI + SQLAlchemy + Alembic, 135 pruebas, cobertura 99 % |
| App | Flutter (MVC), 53 pruebas, `flutter analyze` sin observaciones |
| Base de datos | SQLite en memoria (dev y pruebas), PostgreSQL 16 (Docker y producción) |

---

## 1. Resumen en una frase

Voz Gasto permite registrar ingresos y gastos, organizarlos por categoría, ver
cuánto dinero queda en el mes y recibir avisos cuando una categoría se acerca a
su límite. También permite dictar los movimientos y confirmarlos antes de guardar.

## 2. Estado de cada módulo

| Módulo | Estado | Qué incluye |
|---|---|---|
| Cuenta y sesión | Listo (avance anterior) | Registro, ingreso, renovación y cierre de sesión, perfil, cambio de contraseña, permisos |
| Categorías | Listo (avance anterior + ajuste) | 8 predefinidas, categorías propias, renombrar, dar de baja |
| Movimientos (ingresos y gastos) | **Nuevo** | Registrar, ver, editar, eliminar, historial por mes con filtros y búsqueda |
| Presupuesto y saldo | **Nuevo** | Saldo disponible del mes, gasto por categoría, porcentaje usado |
| Límites por categoría | **Nuevo** | Definir, cambiar y quitar límites; avisos al 80 % y al exceder |
| Registro por voz | Agregado después de este avance | Dictar un gasto o un ingreso y confirmarlo, corregirlo o descartarlo (sección 3.6) |
| Notificaciones push (FCM) | Pendiente | Por ahora los avisos se muestran dentro de la app |

---

## 3. Funcionalidades, explicadas

### 3.1 Cuenta y sesión (avance anterior)

- Crear cuenta con nombre, correo y contraseña (8 a 128 caracteres).
- Iniciar sesión. Si el correo o la contraseña fallan, el mensaje es el mismo para no
  revelar qué cuentas existen.
- La sesión usa dos tokens: uno de acceso de corta duración (JWT, 15 minutos) y uno
  de renovación (7 días) que rota en cada uso. La app renueva sola sin pedir de nuevo
  la contraseña.
- Cerrar sesión, cambiar el nombre y cambiar la contraseña. Al cambiar la contraseña
  se cierran todas las sesiones abiertas.
- Contraseñas guardadas con Argon2. Nunca se devuelven ni se registran en logs.
- La dirección del servidor se puede cambiar desde la pantalla de ingreso, sin
  recompilar la app.

### 3.2 Categorías (avance anterior, con un ajuste nuevo)

- 8 categorías predefinidas para todos: Alimentación, Transporte, Vivienda,
  Servicios, Entretenimiento, Salud, Educación y Otros. No se pueden editar.
- Cada persona puede crear sus propias categorías, renombrarlas y darlas de baja.
- No se permiten nombres repetidos: «ALIMENTACIÓN», «alimentacion» y «Alimentación»
  cuentan como el mismo nombre.
- **Nuevo en este avance:** al dar de baja una categoría:
  - sus gastos pasan automáticamente a «Otros», así no se pierde ningún gasto;
  - su límite se retira.

  Antes esto estaba pendiente.

### 3.3 Movimientos: ingresos y gastos (nuevo)

**Registrar.** Desde Inicio (botones «Ingreso» y «Gasto») o desde «Dictar» →
«Escribirlo».

| Campo | Gasto | Ingreso |
|---|---|---|
| Monto | Obligatorio, de $0,01 a $10.000, hasta 2 decimales | Igual |
| Fecha | Obligatoria, no puede ser futura | Igual |
| Categoría | Obligatoria, solo categorías activas | No aplica |
| Fuente (de dónde viene el dinero) | No aplica | Obligatoria, 2 a 60 caracteres (ej. «Sueldo», «Beca») |
| Descripción | Opcional, hasta 80 caracteres (ej. «Almuerzo») | No aplica |

El monto acepta coma o punto decimal («4,50» o «4.50»). El formulario valida todo
antes de enviar. Si el servidor rechaza algo, el mensaje aparece dentro del formulario
y lo escrito no se pierde.

**Ver y modificar.** Al tocar un movimiento se abre su detalle con:

- monto, tipo, fecha, categoría o fuente, descripción y origen (manual o voz);
- **Editar**, que abre el mismo formulario con los datos cargados;
- **Eliminar**, que pide confirmación antes de borrar.

**Historial** (pestaña «Historial»):

- Navegar mes a mes. No deja avanzar a meses futuros.
- Ver el total de ingresos, de gastos y el balance del mes elegido.
- Filtrar por tipo (Todos / Gastos / Ingresos) y por categoría.
- Buscar por texto (descripción, categoría o fuente), sin importar tildes ni mayúsculas.
- Movimientos agrupados por día («Hoy», «Ayer» o la fecha).
- Deslizar hacia abajo para recargar.

### 3.4 Presupuesto y saldo del mes (nuevo)

- **El presupuesto del mes es la suma de los ingresos del mes.** No se escribe a mano:
  si ganaste $500 este mes, tu presupuesto es $500.
- **Saldo disponible = ingresos − gastos.** Puede quedar negativo si se gasta más de
  lo que entró. Se muestra tal cual, sin bloquear el registro.
- **Porcentaje usado** = gastos ÷ ingresos. Si no hay ingresos, la app explica que hay
  que registrar uno para empezar.
- Gasto por categoría, ordenado de mayor a menor, con barras comparativas.
- Lo que sobra en un mes **no pasa al siguiente**; la app lo indica.
- Cada vez que se registra, edita o elimina un movimiento, el saldo se recalcula solo.

### 3.5 Límites por categoría y avisos (nuevo)

- Ponerle un tope mensual a una categoría. Ejemplo: «Alimentación: máximo $150 en
  diciembre».
- El límite debe ser mayor que 0. Una categoría tiene como máximo un límite por mes.
- Al crear un límite solo se ofrecen las categorías activas que aún no tienen uno.
  Tocar un límite existente permite cambiarlo o quitarlo.
- Cada límite muestra lo gastado, el tope, el porcentaje y el disponible.
- **Tres niveles con color:**

| Nivel | Cuándo | Cómo se ve |
|---|---|---|
| Normal | Menos del 80 % del límite | Barra verde |
| Alerta | Desde el 80 % | Barra ámbar y aviso «Ya usaste el 85 % del límite de …» |
| Excedido | Más del 100 % | Barra roja y aviso «Superaste el límite de … por $X» |

- Inicio muestra las 3 categorías más cerca de agotarse.
- Los límites son **por mes**: el mes siguiente se definen de nuevo.

### 3.6 Registro por voz (agregado después de este avance)

- El botón «Dictar» abre la pantalla de voz. El teléfono convierte la voz en texto
  con `speech_to_text` y el servidor interpreta la frase (`POST /api/voz/interpretar`).
- La app propone el tipo, el monto, la categoría o la fuente y la fecha. La persona
  puede **confirmar**, **corregir** o **descartar**. Nada se guarda sin confirmar (RN3).
- Al confirmar, muestra el saldo total y el de la categoría.
- Si la frase no tiene monto, avisa «No entendí el monto» y permite repetirla o
  escribirla.
- Si la voz o el servidor no responden en 5 segundos, se abre el registro manual con
  el texto reconocido (RNF7).
- Solo interpreta «hoy» y «ayer» (D3). Con otra fecha pide revisarla.
- Precisión: se mide con el banco de frases. Ver
  [PROTOTIPO_VOZ.md](../06-pruebas/PROTOTIPO_VOZ.md).

---

## 4. Reglas del informe que ya se cumplen

| Código | Regla | Dónde se cumple |
|---|---|---|
| RN1 | Monto mayor que 0, máximo $10.000, 2 decimales, sin fechas futuras | Formulario de la app, esquema del servidor y restricción en la base |
| RN2 | El presupuesto del mes es la suma de los ingresos | Cálculo del resumen en el servidor |
| RN3 | Lo dictado se guarda solo después de confirmar | Interpretar una frase no guarda nada; solo se guarda al tocar «Confirmar» |
| RN4 | Al dar de baja una categoría, sus gastos pasan a «Otros» | Servicio de categorías |
| RN6 | Cada persona ve solo sus datos | Todas las consultas filtran por el dueño del token; lo ajeno responde 404 |
| RN7 | El saldo puede ser negativo | Resumen del mes |
| RN8 | Una categoría dada de baja pierde sus límites | Servicio de categorías |
| RF3 | El ingreso tiene fuente | Formulario y validación del servidor |
| RF4 | El gasto tiene categoría y descripción opcional | Formulario y validación del servidor |
| RF5 / RF6 | Editar y eliminar movimientos, con confirmación al eliminar | Detalle del movimiento |
| RF12 / CU13 | Límite por categoría mayor que 0 | Formulario de límite y servidor |
| RF13 / CU14 | Saldo disponible total y por categoría | Inicio y Presupuesto |
| RF14 / CU16 | Aviso al 80 % y al exceder | Presupuesto e Inicio |
| RF16 | Filtros por fecha (mes), tipo y categoría | Historial |
| CU10 2a | Registrar a mano si no se usa el micrófono | Botón «Escribirlo» |

---

## 5. Cómo está construido

```
App Flutter (MVC)                    Backend FastAPI (capas)
─────────────────                    ───────────────────────
Vistas (pantallas)                   api/           rutas HTTP y permisos
   │                                 schemas/       validación de entrada y salida
Controladores (estado)               services/      reglas de negocio
   │                                 repositories/  consultas a la base
Servicios API (HTTP + tokens) ──────▶ models/        tablas (SQLAlchemy)
```

- **App:** cada pantalla tiene un controlador (`MovimientosController`,
  `ResumenController`, `CategoriasController`) que guarda el estado y habla con el
  servidor. Las vistas solo dibujan. Se ignoran las respuestas viejas, por ejemplo
  al cambiar rápido de mes.
- **Servidor:** las rutas solo reciben y responden. Las reglas viven en los servicios
  y las consultas en los repositorios.
- **Errores:** siguen el formato estándar Problem Details:
  - 400: datos inválidos, con la lista de campos;
  - 404: no existe o es de otra persona;
  - 409: se rompe una regla de negocio (por ejemplo, un límite repetido);
  - 500: error inesperado, sin detalles internos.
- **Permisos nuevos de la cuenta:** `movimientos:leer`, `movimientos:escribir`,
  `presupuesto:leer` y `presupuesto:escribir`, además de los 4 que ya existían.

### 5.1 Nuevas tablas (migración `0002`)

**`movimientos`**

| Columna | Tipo | Notas |
|---|---|---|
| id | entero | Clave primaria |
| usuario_id | entero | Dueño |
| categoria_id | entero, opcional | Solo en gastos |
| tipo | `INGRESO` o `GASTO` | |
| monto | numeric(7,2) | Entre 0,01 y 10.000 (restricción en la base) |
| fecha | fecha | |
| fuente | texto(60), opcional | Solo en ingresos |
| descripcion | texto(80), opcional | Solo en gastos. **Agregada:** no estaba en el modelo E-R, pero RF4 la pide |
| origen | `MANUAL` o `VOZ` | Preparado para el registro por voz |
| creado_en | fecha y hora | |

La base también verifica que un gasto tenga categoría y no tenga fuente, y que un
ingreso tenga fuente y no tenga categoría.

**`limites_categoria`**

| Columna | Tipo | Notas |
|---|---|---|
| id | entero | Clave primaria |
| usuario_id | entero | Dueño |
| categoria_id | entero | |
| mes | fecha | Primer día del mes |
| monto_limite | numeric(7,2) | Mayor que 0 |

Hay una restricción única sobre (usuario, categoría, mes): un solo límite por
categoría al mes.

### 5.2 API nueva

| Método y ruta | Qué hace | Respuesta |
|---|---|---|
| `GET /api/movimientos?anio&mes&tipo&categoria_id` | Historial del mes (por defecto, el actual) con filtros | 200 lista |
| `GET /api/movimientos/{id}` | Ver un movimiento | 200 o 404 |
| `POST /api/movimientos` | Registrar | 201 + cabecera `Location` |
| `PUT /api/movimientos/{id}` | Editar | 200 |
| `DELETE /api/movimientos/{id}` | Eliminar | 204 |
| `GET /api/presupuesto?anio&mes` | Resumen: ingresos, gastos, disponible, % usado y saldo por categoría con su nivel | 200 |
| `GET /api/limites?anio&mes` | Límites del mes | 200 lista |
| `POST /api/limites` | Definir un límite | 201; 409 si ya existe en ese mes |
| `PUT /api/limites/{id}` | Cambiar el monto | 200 |
| `DELETE /api/limites/{id}` | Quitar el límite | 204 |
| `POST /api/voz/interpretar` | Convertir una frase en una propuesta, sin guardarla | 200 |

Todo exige sesión. El contrato OpenAPI está actualizado en
`postman/specs/vozgasto.openapi.json` y se puede probar en Swagger (`/docs`).

---

## 6. Pantallas de la app

| Pestaña | Contenido |
|---|---|
| **Inicio** | Saludo, saldo disponible con barra de avance, ingresos y gastos del mes, tarjeta «Registra hablando», botones Ingreso / Gasto, límites más comprometidos, gasto por categoría y últimos 5 movimientos |
| **Historial** | Selector de mes, balance, búsqueda, filtros por tipo y categoría, lista agrupada por día |
| **Presupuesto** | Saldo, gastado, % usado, días restantes del mes, avisos de alerta y exceso, lista de límites, botón para definir límites |
| **Categorías** | Predefinidas y propias, crear, renombrar, dar de baja |
| **Mi cuenta** | Perfil, cambio de contraseña, cerrar sesión |
| **Dictar** (botón flotante) | Micrófono, texto reconocido y propuesta para confirmar, corregir o descartar; botón «Escribirlo» |

Todas las pantallas muestran estados de carga, error con «Reintentar» y mensajes
cuando todavía no hay datos.

---

## 7. Calidad y pruebas

| | Backend | App |
|---|---|---|
| Pruebas | 135 (antes 99) | 53 |
| Cobertura | 99 % (mínimo exigido: 70 %) | — |
| Análisis estático | `ruff check` sin errores | `flutter analyze` sin observaciones |
| Formato | `ruff format` | `dart format` |

**Qué cubren las pruebas nuevas:**

- **Backend:**
  - CRUD completo de movimientos y de límites;
  - validaciones de monto, fecha, fuente y categoría;
  - que nadie pueda ver ni tocar los datos de otra persona;
  - el paso de gastos a «Otros» al dar de baja una categoría;
  - el saldo negativo;
  - los niveles de alerta al 20, 80, 100 y 120 %;
  - los límites repetidos.
- **App:**
  - registrar un gasto y verlo en Inicio;
  - que un ingreso exija su fuente;
  - editar y eliminar con confirmación;
  - filtrar el historial;
  - avisos de exceso y definición de límites;
  - la pantalla de voz;
  - el comportamiento de los controladores.
- La app se probó también a mano en un emulador Android (Pixel 7, Android 16) contra
  el backend local.

**Errores encontrados y corregidos durante el avance:**

1. Al cambiar la categoría de un gasto, la respuesta mostraba el nombre de la
   categoría anterior.
2. Con un gasto mayor al límite (por ejemplo 104 %), la barra de progreso fallaba en
   modo depuración por accesibilidad.
3. Al guardar un límite, el formulario fallaba porque la categoría elegida desaparecía
   de la lista antes de cerrarse.
4. En la pantalla de voz, el aviso tapaba el botón «Escribirlo». Ahora aparece dentro
   de la pantalla.
5. En modo dev (base en memoria), el servidor se caía cuando la app pedía varias cosas
   a la vez al entrar. Ahora la base en memoria atiende las consultas en fila.
   Producción con PostgreSQL no cambia. Se verificó con 200 peticiones en paralelo,
   sin fallos.

---

## 8. Guion sugerido para la demostración (5 a 7 minutos)

**Antes de exponer:**

```powershell
# Terminal 1: servidor
cd backend
.venv\Scripts\python -m uvicorn app.main:app --port 8000

# Terminal 2: emulador y app
flutter emulators --launch vozgasto_pixel7
cd mobile
flutter run
```

En dev la base vive en memoria: al reiniciar el servidor hay que crear la cuenta de
nuevo.

**Recorrido:**

1. **Crear cuenta** y entrar. Mostrar Inicio vacío: el aviso dice que el presupuesto
   es la suma de los ingresos (RN2).
2. **Registrar un ingreso** de $500, fuente «Sueldo». Primero intentar guardar sin
   fuente para mostrar la validación (RF3). El saldo pasa a $500.
3. **Registrar gastos:**
   - $120 en Alimentación, descripción «Supermercado»;
   - $25 en Servicios.

   Intentar un monto de $20.000 para mostrar el máximo (RN1).
4. **Presupuesto → definir límites:**
   - Alimentación $140, que queda en alerta (86 %);
   - Servicios $20, que queda excedido.

   Mostrar los avisos y los colores (RF14).
5. **Historial:** filtrar por «Gastos» y por la categoría Alimentación, y buscar
   «super» (RF16).
6. **Editar** el gasto del supermercado a $100 y ver cómo cambian el saldo y el nivel
   del límite. **Eliminar** un movimiento y mostrar la confirmación (RF6).
7. **Categorías:** crear una categoría propia, registrar un gasto en ella y darla de
   baja. Volver a Historial: el gasto ahora está en «Otros» (RN4).
8. **Dictar:** decir «gasté 12 dólares en comida», mostrar la propuesta y confirmarla.
   Después decir «compré comida» para mostrar el aviso «No entendí el monto».
9. Opcional: abrir Swagger en `http://localhost:8000/docs` y mostrar `GET /api/presupuesto`.

---

## 9. Decisiones tomadas y pendientes

**Decisiones a comunicar al equipo:**

- Se agregó la columna `descripcion` a `movimientos`, que no estaba en el modelo E-R.
  Hay que actualizar el diagrama.
- Los límites valen solo para su mes, como indica el E-R. No se copian solos al mes
  siguiente.
- Los avisos del 80 % y del exceso se muestran en pantalla. La tabla «Alerta enviada»
  del E-R todavía no se usa.
- Quien ya tenía una sesión abierta debe volver a ingresar para recibir los permisos
  nuevos.

**Pendiente para próximos sprints:**

| Pendiente | Tecnología prevista |
|---|---|
| Notificaciones push al 80 % y al exceder | Firebase Cloud Messaging (tabla `Dispositivo`) |
| Uso sin conexión | SQLite local en el teléfono |
| Historial de alertas enviadas | Tabla `Alerta enviada` |

---

## 10. Preguntas que pueden hacer, con respuesta corta

- **¿Por qué el presupuesto no se escribe a mano?** Porque el informe define que el
  presupuesto del mes es lo que ingresa en el mes (RN2). Lo que la persona decide son
  los límites por categoría.
- **¿Qué pasa si gasto más de lo que gané?** El saldo queda negativo y se muestra así
  (RN7). No se bloquea el registro porque el gasto ya ocurrió.
- **¿Puedo ver los datos de otra persona cambiando el id en la URL?** No. Toda
  consulta filtra por el dueño del token, y lo ajeno responde 404, como si no
  existiera (RN6).
- **¿Qué pasa con los gastos de una categoría que borro?** No se pierden: pasan a
  «Otros» (RN4), y el límite de esa categoría se retira (RN8).
- **¿Cómo entiende la voz?** El teléfono la convierte en texto y el servidor la
  interpreta con reglas propias, sin enviar los datos a una inteligencia artificial
  externa. Siempre pide confirmar antes de guardar.
- **¿Cómo saben que funciona?** 188 pruebas automáticas (135 del servidor y 53 de la
  app), análisis estático sin errores y prueba manual en emulador.
