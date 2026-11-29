# Plan de entregas y revisión del cronograma

## 1. Qué se encontró en el cronograma del anteproyecto

Las semanas se cuentan como la semana 1 a 4 de cada mes, igual que en el formato.

| Actividad (anteproyecto) | Semana marcada |
|---|---|
| Diseño participativo con la comunidad | Agosto 2 |
| Levantamiento de requerimientos | Agosto 2 |
| Arquitectura técnica y diseño de base de datos | Agosto 3 |
| Backend: API y base de datos | Agosto 4 |
| Aplicación móvil | Septiembre 1 |
| Tablero web | Septiembre 2 |
| Integración app, web y backend | Septiembre 3 |
| Pruebas funcionales y de usabilidad | Septiembre 4 |
| Consolidación de resultados de pruebas | Septiembre 4 y Octubre 1 |
| Piloto (6 semanas) | Octubre 1 a Noviembre 2 |
| Documentación técnica y manual | Octubre 1 a Noviembre 1 |
| Documentación para la DNDA | Noviembre 1 y 2 |
| Retroalimentación final y ajustes | Noviembre 2 |
| Consolidación del documento final | Noviembre 3 |
| Sustentación | Noviembre 3 |

### Problemas

1. **Es un cronograma en cascada, no XP.** Cada componente (backend, app, web) tiene una semana y va uno detrás del otro;
   la integración ocurre una sola vez y las pruebas vienen al final. En XP el sistema crece por **historias de usuario completas**
   en iteraciones cortas: cada iteración toca backend, app y web a la vez, se integra varias veces al día y las pruebas se escriben
   junto con el código.
2. **Atraso real a hoy (12 de septiembre).** Según el cronograma ya deberían estar el backend y la base de
   datos (agosto 4) y la app (septiembre 1). La app 1.0.0 sí existe (compilada el 3 de septiembre, coincide con septiembre 1),
   pero **no hay API, base de datos ni tablero web**: la app guarda todo en memoria y no comparte datos entre celulares. Sin eso no
   se puede hacer el piloto.
3. **Una semana para diseño participativo y requerimientos es muy poco.** El formato de Interacción Social (Turnitin) compromete
   mínimo 4 talleres de escucha y diseño y 2 sesiones de validación de prototipos.
4. **La semana 1 de agosto está vacía** y no hay actividad para el **sistema de notificaciones**, que sí aparece como entregable.
5. **Consolidación del documento final y sustentación en la misma semana (noviembre 3).** No deja tiempo para que el director y el
   comité revisen. Además dice "documento final del **anteproyecto**"; debería decir **monografía**.
6. **Inconsistencias entre documentos**, que el comité puede notar:
   - El anteproyecto y la monografía dicen **XP**; el formato de Interacción Social dice **CDIO**.
   - El piloto dura **6 semanas** en el anteproyecto y **3 meses** en el formato de Interacción Social.
   - El formato de Interacción Social habla de 3 a 5 estudiantes; el trabajo de grado es de 2.

   Conviene aclarar en la monografía que el trabajo de grado es el componente de software del proyecto de Interacción Social
   y que XP se usa dentro de la etapa "Implementar" de CDIO. Así ambos documentos quedan coherentes.

## 2. Plan de entregas propuesto (XP)

Iteraciones de **2 semanas** (lunes a viernes). Cada iteración empieza con el **juego de la planificación** (escoger historias
según la velocidad) y termina con una **demostración** a productores o al director y una **retrospectiva**.

| Fase XP | Fechas | Contenido | Entregable |
|---|---|---|---|
| Exploración | Agosto (hecha) | Talleres, historias de usuario, arquitectura, modelo E-R, prototipos | Historias, diagramas (figuras 1 a 4) |
| **Entrega 1** | hasta 3 sep (hecha) | HU-01 a HU-07 | App móvil 1.0.0 |
| Reconstrucción | 12 sep | Recuperar código, pruebas automáticas, CI, repositorio | Repositorio en GitHub |
| **Iteración 1** | 14 – 25 sep | HU-08 (API + base de datos), HU-09 (datos personales) | App 1.1.0 con datos compartidos |
| **Iteración 2** | 28 sep – 9 oct | HU-10 (tablero web en Flutter web), HU-11 (validación comunitaria), prueba de usabilidad en 2 mercados | **Entrega 2**: app 1.2.0 + tablero web; inicia el piloto |
| **Iteración 3** | 12 – 23 oct | HU-12 (sin señal), HU-13 (alertas), ajustes del piloto | App 1.3.0 |
| Producción (piloto) | 5 oct – 13 nov | 6 semanas de uso real; ajustes pequeños cada semana | Registros de uso, encuestas SUS |
| Mantenimiento | 26 oct – 13 nov | Solo correcciones y lo que pidan los productores | Versiones de corrección |
| Cierre | 26 oct – 13 nov | Manual pedagógico, manual técnico, documentos DNDA | Manuales y paquete DNDA |
| Cierre | 16 – 20 nov | Consolidar resultados y la monografía; revisión del director | Monografía final |
| Cierre | 23 – 27 nov | Sustentación | — |

> El piloto arranca el 5 de octubre, a mitad de la iteración 2, con la versión que ya tenga datos compartidos (iteración 1).
> Eso es válido en XP (*entregas pequeñas*): lo que se termine en las iteraciones 2 y 3 se publica durante el piloto.

## 3. Cronograma corregido para el formato del anteproyecto

`█` = semana con actividad. Semana 1 = la que empieza el primer lunes del mes (sep: 7, 14, 21, 28 · oct: 5, 12, 19, 26 · nov: 2, 9, 16, 23).

| Actividad | Ago 1-4 | Sep 1-4 | Oct 1-4 | Nov 1-4 |
|---|---|---|---|---|
| Exploración: diseño participativo, historias de usuario y requerimientos | `█ █ ░ ░` | `░ ░ ░ ░` | `░ ░ ░ ░` | `░ ░ ░ ░` |
| Exploración: arquitectura, modelo de datos y prototipos | `░ █ █ ░` | `░ ░ ░ ░` | `░ ░ ░ ░` | `░ ░ ░ ░` |
| Entrega 1: app móvil (HU-01 a HU-07) | `░ ░ █ █` | `█ ░ ░ ░` | `░ ░ ░ ░` | `░ ░ ░ ░` |
| Iteración 1: API y base de datos (HU-08, HU-09) | `░ ░ ░ ░` | `░ █ █ ░` | `░ ░ ░ ░` | `░ ░ ░ ░` |
| Iteración 2: tablero web y validación comunitaria (HU-10, HU-11) | `░ ░ ░ ░` | `░ ░ ░ █` | `█ ░ ░ ░` | `░ ░ ░ ░` |
| Iteración 3: registro sin señal y alertas (HU-12, HU-13) | `░ ░ ░ ░` | `░ ░ ░ ░` | `░ █ █ ░` | `░ ░ ░ ░` |
| Pruebas unitarias, de aceptación e integración continua (en cada iteración) | `░ ░ █ █` | `█ █ █ █` | `█ █ █ █` | `░ ░ ░ ░` |
| Pruebas de usabilidad en mercados | `░ ░ ░ ░` | `░ ░ ░ ░` | `█ ░ ░ █` | `░ ░ ░ ░` |
| Piloto de uso (6 semanas) | `░ ░ ░ ░` | `░ ░ ░ ░` | `█ █ █ █` | `█ █ ░ ░` |
| Manual pedagógico y manual técnico | `░ ░ ░ ░` | `░ ░ ░ ░` | `░ ░ █ █` | `█ █ ░ ░` |
| Documentación para registro ante la DNDA | `░ ░ ░ ░` | `░ ░ ░ ░` | `░ ░ ░ ░` | `█ █ ░ ░` |
| Consolidación de resultados y de la monografía | `░ ░ ░ ░` | `░ ░ ░ ░` | `░ ░ ░ ░` | `░ █ █ ░` |
| Sustentación del trabajo de grado | `░ ░ ░ ░` | `░ ░ ░ ░` | `░ ░ ░ ░` | `░ ░ ░ █` |

> Ajuste las filas de agosto a lo que **realmente** se hizo en agosto. El cronograma del anteproyecto es un plan; si en la
> monografía se reporta lo ejecutado, debe corresponder a lo que pasó, con sus fechas reales.
