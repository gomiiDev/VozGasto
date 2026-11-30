# Arquitectura de Voz Gasto

Versión final aprobada del **Taller 1: Arquitectura de la aplicación** (Grupo 4, NRC 36848).

## Documentos

| Documento | PDF | Fuente editable |
|---|---|---|
| Documento de arquitectura | [Taller1_NRC36848_Grupo04_VozGasto_Arquitectura.pdf](Taller1_NRC36848_Grupo04_VozGasto_Arquitectura.pdf) | [.docx](fuentes/Taller1_NRC36848_Grupo04_VozGasto_Arquitectura.docx) |
| Presentación final | [Presentacion_Taller1_Arquitectura_VozGasto.pdf](Presentacion_Taller1_Arquitectura_VozGasto.pdf) | [.pptx](fuentes/Presentacion_Taller1_Arquitectura_VozGasto.pptx) |

La versión preliminar (parte 2, 11-nov) queda como historial en [anteriores/](anteriores/).

## Resumen

| Nivel | Arquitectura | Tecnología | Dónde se aplica |
|---|---|---|---|
| General | Cliente-servidor de tres niveles | — | App móvil ↔ API ↔ base de datos |
| Nivel 1 · Cliente | MVC | Flutter (Android 10+ e iOS), SQLite para gastos pendientes | [mobile/lib/](../../mobile/lib/) |
| Nivel 2 · Servidor | Capas cerradas (presentación → negocio → datos) | FastAPI · Python 3.12 | [backend/app/](../../backend/app/) |
| Nivel 3 · Datos | Relacional | PostgreSQL 16 (volumen persistente, sin exposición a Internet) | Contenedor `db` |

Servicios externos: reconocedor de voz del sistema operativo (voz → texto) y Firebase Cloud Messaging (avisos de límite).

El servidor interpreta la frase, calcula el saldo y decide las alertas. Así la app aplica las mismas reglas en Android y en iOS, y la interpretación de frases puede mejorar sin publicar una nueva versión de la app. Ningún movimiento dictado se guarda sin la confirmación del usuario (RN3).

## Diagramas

| Diagrama | Imagen | Vector / fuente |
|---|---|---|
| Vista general: tres niveles y servicios externos | [PNG](diagramas/Diagrama_Contexto_Niveles_VozGasto.png) | [SVG](diagramas/Diagrama_Contexto_Niveles_VozGasto.svg) |
| Despliegue: dónde se ejecuta cada parte | [PNG](diagramas/Diagrama_Despliegue_VozGasto.png) | [SVG](diagramas/Diagrama_Despliegue_VozGasto.svg) |
| Nivel 3: datos | [PNG](diagramas/Diagrama_Nivel3_Datos_VozGasto.png) | [SVG](diagramas/Diagrama_Nivel3_Datos_VozGasto.svg) |
| Secuencia de CU10 Registrar movimiento por voz | [PNG](diagramas/Diagrama_Secuencia_CU10_VozGasto.png) | [SVG](diagramas/Diagrama_Secuencia_CU10_VozGasto.svg) · [PlantUML](diagramas/Diagrama_Secuencia_CU10_VozGasto.puml) |
| Modelo entidad-relación | [PNG](diagramas/Modelo_Entidad_Relacion_VozGasto.png) | — |

Las versiones detalladas (todos los componentes y flujos alternativos) están en [diagramas/version_detallada/](diagramas/version_detallada/).

![Vista general](diagramas/Diagrama_Contexto_Niveles_VozGasto.png)

![Despliegue](diagramas/Diagrama_Despliegue_VozGasto.png)

![Modelo entidad-relación](diagramas/Modelo_Entidad_Relacion_VozGasto.png)

Diagrama editable (draw.io): https://drive.google.com/file/d/1ZvL8NIA121z2vQ97DggJK3tBm3BVnbpm/view?usp=sharing
