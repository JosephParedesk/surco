# Historias de usuario

Formato: *Como* [rol] *quiero* [acción] *para* [beneficio]. Estimación en **puntos ideales**
(1 punto = 1 día de trabajo en pareja sin interrupciones). Prioridad: **A** imprescindible, **B** importante, **C** deseable.

Roles: **Visitante** (cualquier persona, sin sesión) y **Productor** (con cuenta), según el diagrama de casos de uso.

> Las historias HU-01 a HU-07 se escribieron a partir de la versión 1.0.0 ya construida. Las HU-08 a HU-13 salen del
> anteproyecto. **Todas deben revisarse con los productores en los talleres.** Anote en cada tarjeta la fecha y el
> taller donde se validó; esa anotación es la evidencia del diseño participativo.

## Entrega 1 — App móvil 1.0.0 (hecha)

### HU-01 · Ver los precios de hoy
**Como** visitante **quiero** ver al abrir la app los últimos precios registrados **para** saber rápido cómo está el mercado.
- Prioridad A · 1 punto · Estado: hecha
- Aceptación: sin iniciar sesión se ve un precio por producto, el más reciente primero, con mercado, unidad y flecha de tendencia.

### HU-02 · Buscar precios
**Como** visitante **quiero** buscar por producto o por mercado y filtrar con chips **para** encontrar solo lo que me interesa.
- Prioridad A · 1 punto · Estado: hecha
- Aceptación: al escribir "plaza" aparecen solo los precios de la Plaza de Mercado; si no hay resultados sale "No encontramos ese producto. Pruebe con otra palabra."

### HU-03 · Ver el historial de un producto
**Como** visitante **quiero** ver la gráfica de precios por mercado y quién reportó cada uno **para** comparar mercados antes de vender.
- Prioridad A · 3 puntos · Estado: hecha
- Aceptación: muestra más barato, más caro y último; un color por mercado; filtros por mercado, unidad y persona; si no hay datos con esos filtros, lo dice.

### HU-04 · Registrar un precio
**Como** productor **quiero** registrar paso a paso a qué precio vendí (producto, mercado, unidad, precio y si subió o bajó) **para** compartirlo con la comunidad.
- Prioridad A · 3 puntos · Estado: hecha
- Aceptación: solo acepta números mayores que cero; si no marco la tendencia, la app la calcula contra el último precio del mismo producto, mercado y unidad; al guardar sale "¡Precio guardado!" con el resumen.

### HU-05 · Iniciar sesión
**Como** productor **quiero** entrar con mi número de celular y una contraseña **para** que mis registros queden a mi nombre.
- Prioridad A · 1 punto · Estado: hecha. Desde HU-08 la sesión va contra el servidor y queda guardada en el celular.
- Aceptación: al tocar "Registrar" sin sesión se pide iniciar sesión; con datos incorrectos sale "Número o contraseña incorrectos."

### HU-06 · Crear cuenta
**Como** productor nuevo **quiero** crear mi cuenta con nombre, celular y contraseña **para** poder registrar precios.
- Prioridad A · 1 punto · Estado: hecha
- Aceptación: el celular debe tener 10 números y empezar por 3; la contraseña al menos 6 caracteres; no se repiten celulares.

### HU-07 · Ayuda
**Como** visitante **quiero** una explicación sencilla de cómo usar la app y qué significan las flechas **para** usarla sin ayuda de nadie.
- Prioridad B · 0,5 puntos · Estado: hecha

## Pendientes (Entregas 2 y 3)

### HU-08 · Precios compartidos entre todos
**Como** productor **quiero** que los precios que registro los vean los demás desde su celular **para** que la información sea realmente de la comunidad.
- Prioridad A · 5 puntos · Iteración 1
- Tareas: API REST (login, registro, consulta), base de datos según el modelo entidad-relación, contraseñas con hash, token de sesión, cambiar `EstadoPrecios` para que use la API.
- Aceptación: registro un precio en el celular A y aparece en el celular B al actualizar; al cerrar y abrir la app los datos siguen ahí.
- Estado: **hecha**. Backend Spring Boot + PostgreSQL (Flyway, BCrypt, JWT) desplegado en Render, con la base en Neon;
  app conectada a la API y pruebas automáticas en ambos lados, incluida la de dos celulares
  (`estado_precios_test.dart`: «lo que registra un celular lo ve otro celular al actualizar»).
- Tecnología: Spring Boot 4.1 con arquitectura limpia (capas `domain`, `application`, `infraestructure`); PostgreSQL.

### HU-09 · Autorización de datos personales
**Como** productor **quiero** saber qué datos míos se guardan y aceptarlo **para** confiar en la plataforma (Ley 1581 de 2012).
- Prioridad A · 1 punto · Estado: **hecha** (11 oct 2026)
- Aceptación: al crear cuenta hay que marcar la autorización de tratamiento de datos; viene sin marcar y sin ella no
  se crea la cuenta. La casilla dice en una línea qué se guarda y para qué, y al lado está el texto completo con los
  derechos del titular.
- La regla también está en el servidor, no solo en la pantalla: `POST /api/auth/registro` responde 400 si llega sin
  autorización. Una validación que solo viva en el celular no protege nada.
- Queda **constancia**: se guarda la fecha de la autorización y la versión de la política que el productor aceptó, que
  es lo que la ley pide poder demostrar (`usuario.fecha_autorizacion`, `usuario.politica_version`).
- El texto completo está en [`politica-de-tratamiento-de-datos.md`](../politica-de-tratamiento-de-datos.md); la app
  muestra el mismo contenido en un cuadro de diálogo.
- Consultar precios **no** exige cuenta ni autorización: solo reportar.

### HU-10 · Tablero web
**Como** productor u organización (por ejemplo Asocítricos) **quiero** ver en un computador los históricos y tendencias por producto y mercado **para** analizar mejor los precios.
- Prioridad A · 5 puntos · Iteración 2
- Aceptación: tabla y gráficas por producto con filtro por categoría y comparación entre mercados, con los mismos datos de la app.
- Tecnología: **Flutter web**, en un proyecto aparte (`tablero/`) con `fl_chart`. Diseño adaptado a pantalla ancha.
- Estado: **hecha** (28 de septiembre de 2026). El tablero es una **aplicación aparte** de la app móvil
  (carpeta `tablero/`, con su propio `pubspec.yaml` y su propio `flutter build web`), que se ve como un
  sitio web —encabezado, contenido centrado y pie de página—. Al principio era de solo consulta; hoy trae también las
  pantallas de la app (precios, registrar, sesión, mis reportes y ayuda) y, para administradores, el panel de
  monitoreo. Tiene su propia copia del dominio, los datos y el estado de la app (unos 70 archivos iguales): un cambio
  en uno hay que repetirlo en el otro, deuda anotada en el manual técnico. Muestra:
  1. chips para filtrar por categoría ("cuál fue la fruta más cara");
  2. cuatro tarjetas de resumen: lo más caro, lo más barato, el producto que más varía y cuántos precios se han reportado;
  3. gráfica de barras con el precio promedio por producto, y la franja del mínimo al máximo detrás de cada barra;
  4. anillo con el reparto de reportes por categoría: de qué habla más la comunidad;
  5. barras de actividad de los últimos 14 días: cuántos precios se reportaron cada día;
  6. línea de cómo ha cambiado día a día el precio del producto elegido;
  7. barras de en qué mercado se paga mejor ese producto;
  8. cuántos productos subieron, bajaron o siguen igual en su último reporte;
  9. tabla estadística con una fila por producto y unidad: reportes, precio más bajo y más alto **con su fecha y su
     mercado**, promedio y último precio con su tendencia; al tocar una fila cambian las gráficas del producto;
  10. **mapa de calor** producto × mercado: en verde el mercado donde está más barato y en naranja donde está más
      caro, con flechas ↓ ↑ además del color para quien no distingue los colores;
  11. tabla **en vivo** "Lo que se está registrando": los últimos precios reportados con la hora, el mercado y quién
      los reportó. El tablero vuelve a consultar el servidor **cada 20 segundos** (con aviso "En vivo" y la hora de
      la última consulta, más un botón para actualizar de inmediato), así que lo que alguien registra desde el
      celular aparece solo.

  Además:
  - **Barra de filtros plegable**: en pantalla solo se ve el botón "Filtros" (con el número de los que
    están puestos) y, al lado, una línea que resume qué se está mirando; al tocarlo se despliegan
    todas las opciones. Todos los paneles respetan a la vez: **categoría**, **periodo** (última semana, último
    mes, todo o un rango escogido en el calendario), **mercado**, **unidad de venta**, **búsqueda por nombre** (sin
    tildes y en singular: "papas" encuentra "Papa"), **solo datos de la última semana** y **orden de la tabla**
    (precio, producto, reportes, variación o más reciente, en los dos sentidos). Un botón quita todos los filtros.
    Las columnas de la tabla también ordenan al tocar su encabezado.
  - **Relieve y movimiento**: cada panel es una tarjeta con sombra que se levanta al pasar el cursor, los paneles
    aparecen con una transición, las cifras cuentan hasta su valor, las gráficas y las barras se dibujan animadas y
    los chips cambian de color con una transición. No es adorno: ayuda a ver qué cambió cuando se mueve un filtro.
  - **Fondo propio**: un degradado muy suave con manchas de luz y siluetas de hojas en los verdes del proyecto
    (`lib/ui/fondo.dart`), igual que en la app móvil, para que la pantalla no se vea como una hoja en blanco.
    Todo va con transparencias muy bajas para no competir con los datos.
  - **Descargar CSV e imprimir**: la tabla se baja en un archivo que Excel abre con las tildes bien, y el botón de
    imprimir sirve también para guardar el tablero en PDF. Es lo que piden las organizaciones (Asocítricos, alcaldía).
  - **Mini gráfica en cada fila**: la forma del precio de los últimos días, sin tener que abrir nada.
  - **Variación frente a la semana pasada** (`+12 %`, `−5 %`), con flecha además del color.
  - **Comparador**: se marcan hasta tres productos en la tabla y se dibujan juntos en la misma línea de tiempo, cada
    uno con su color y su tipo de trazo.
  - **Confianza en el dato (adelanto de la HU-11)**: con menos de cinco reportes se muestra la **mediana** en vez del
    promedio (y se dice cuál se usó), los precios que se salen de 1,5 veces el rango intercuartílico se marcan con
    "revisar" en vez de borrarse, se muestra **cuántas personas distintas** reportaron cada producto, y los datos de
    más de una semana salen marcados como viejos.
- Cálculos en el dominio: `ConsultarEstadisticas` (`domain/usecase/`) y `EstadisticaProducto` (`domain/model/`), sin
  Flutter ni red, probados en `tablero/test/estadisticas_test.dart` y `tablero/test/tablero_test.dart` (aceptación).
- Se agrupa por **producto y unidad**: mezclar el precio de un bulto con el de un kilo daría un promedio sin sentido.
- Falta (queda para el piloto): precio comparable por kilo, que exige acordar las equivalencias (bulto, arroba,
  canastilla) en un taller con los productores.

### HU-11 · Validación comunitaria
**Como** visitante **quiero** saber si un precio es confiable **para** no tomar decisiones con un dato equivocado.
- Prioridad B · 3 puntos · Iteración 2
- Idea a validar en taller: marcar un precio como "confirmado" cuando hay otros registros parecidos del mismo producto y mercado en las últimas 48 horas, y como "revisar" cuando se aleja mucho del promedio.

### HU-12 · Registrar sin señal
**Como** productor **quiero** registrar un precio aunque no tenga internet en el mercado **para** no perder el dato.
- Prioridad B · 3 puntos · Iteración 3 · Programación en pareja obligatoria (sincronización)
- Aceptación: el registro queda pendiente y se envía solo cuando vuelve la conexión, sin duplicarse.
- Estado: **hecha** (30 oct 2026). Sin señal, el precio queda en el celular (`PreciosSinSenal`, en `domain/usecase/`) y la
  pantalla dice «Guardado en su celular». Sale solo al abrir la aplicación, al entrar, cada 45 segundos y al volver a ella.
- Sin duplicarse: cada precio lleva una clave (UUID) desde el primer intento. Si el servidor alcanzó a guardarlo y la
  respuesta se perdió, el reenvío llega con la misma clave y el servidor devuelve el que ya tenía (migración `V8`).
- Queda con la hora en que se guardó en el celular, no con la hora en que volvió la señal. Uno de hace más de una
  semana se rechaza y se le avisa al productor. El catálogo se guarda en el celular para poder abrir la app sin señal.
- Pruebas: `app/test/sin_senal_test.dart`, `app/test/flujo_registro_test.dart` y `IntegracionApiTest` en el backend.

### HU-13 · Alertas de precio
**Como** productor **quiero** recibir un aviso cuando cambie el precio de un producto que sigo **para** decidir cuándo vender.
- Prioridad C · 3 puntos · Estado: **hecha** (9 oct 2026)
- Aceptación: al abrir la aplicación, el inicio muestra los productos seguidos cuyo precio cambió desde la última vez
  que el productor los vio, con el precio anterior, el nuevo, la flecha y el porcentaje; se toca el aviso y se abre el
  historial; se toca «Entendido» y se dan todos por vistos.
- Marcar un producto guarda su precio del momento como visto, así que seguir algo no dispara un aviso de una vez, y la
  primera vez no hay avisos porque no hay con qué comparar.
- **Alcance**: el aviso aparece cuando la aplicación consulta precios (al abrirse o al deslizar hacia abajo), no con el
  celular apagado. Para eso haría falta un servidor empujando notificaciones push, que queda para después del piloto.
- Cálculo en el dominio: `ConsultarAlertas` (`domain/usecase/`), probado sin Flutter ni red en `test/alertas_test.dart`.

### HU-14 - Registrar un producto que no está en la lista
**Como** productor **quiero** agregar un producto que no aparece en la lista **para** poder reportar su precio.
- Prioridad A · 3 puntos · Estado: **hecha** (28 sep 2026)
- Quién puede: cualquier productor con cuenta; queda registrado quién lo agregó.
- Aceptación: al buscar "uchuva" y no encontrarla, aparece el botón "Agregar Uchuva"; el formulario propone un emoji
  a partir del nombre y permite cambiarlo; el producto queda disponible para todos los productores.
- Contra duplicados: el nombre se guarda también normalizado (sin tildes, en minúscula y en singular) con restricción
  de unicidad. Si alguien agrega "PAPAS" y ya existe "Papa", el servidor devuelve el que ya estaba.
- Efecto en HU-08: el catálogo dejó de estar fijo en la app; ahora se pide a `GET /api/catalogo`.

### HU-15 · Corregir o borrar un precio que reporté
**Como** productor **quiero** corregir o borrar un precio que reporté mal **para** que la información de la comunidad
quede bien.
- Prioridad A · 3 puntos · Estado: **hecha** (9 oct 2026)
- Aceptación: en la pestaña «Lo mío» aparecen solo los precios que reportó esa persona; cada uno se puede corregir
  (valor y flecha) o borrar con una confirmación. Si el precio es de otra persona, el servidor responde que no y la
  aplicación ni lo muestra.
- Quién puede: solo el autor. Quién es el autor lo decide el servidor con el token, nunca la ruta ni el cuerpo de la
  petición: una validación que solo viva en el celular no protege nada.
- El precio se borra de verdad y no se marca como anulado, porque un precio equivocado que siguiera guardado seguiría
  desviando la estadística del tablero, que es justo lo que se quiere evitar.
- Endpoints: `PUT /api/precios/{id}` y `DELETE /api/precios/{id}`.

### HU-16 · Mis productos
**Como** productor **quiero** marcar los productos que cultivo **para** no tener que buscarlos entre todos cada vez.
- Prioridad B · 2 puntos · Estado: **hecha** (9 oct 2026)
- Aceptación: una estrella en cada tarjeta marca el producto; los marcados quedan de primeros en la lista y un filtro
  «Solo mis productos» deja ver únicamente esos. Siguen marcados al volver a abrir la aplicación.
- Se guardan en el celular, no en el servidor: es una preferencia de cada quien y no un dato de la comunidad.

### HU-17 · Compartir un precio por WhatsApp
**Como** productor **quiero** mandar un precio al grupo de la vereda **para** que lo vean los vecinos que no tienen la
aplicación.
- Prioridad B · 2 puntos · Estado: **hecha** (9 oct 2026)
- Aceptación: un botón en el detalle del producto y otro en cada reporte arman un mensaje que se entiende solo
  —producto, precio, unidad, mercado, cuándo, si subió o bajó, quién lo reportó y de dónde salió el dato— y abren el
  menú de compartir del celular.
- No se abre WhatsApp directamente: así sirve igual para mensajes de texto o Telegram y no hay que pedir permisos de
  otra aplicación.
- En el campo la información circula por WhatsApp y no por aplicaciones: esta historia es la que saca el dato del
  celular de quien instaló la app.

### HU-18 · Letra grande y alto contraste
**Como** productor que ve poco **quiero** agrandar la letra y marcar más los contornos **para** poder leer la pantalla.
- Prioridad B · 2 puntos · Estado: **hecha** (9 oct 2026)
- Aceptación: dos interruptores al final de la ayuda. La letra grande multiplica por 1,35 la escala que ya tenga puesta
  el celular, así que quien ya la tenía grande no la ve achicarse. El alto contraste pone fondo blanco, bordes marcados
  y quita las figuras del fondo.
- La aplicación recuerda cómo lo dejó: los ajustes se guardan en el celular.
- Varios de los productores del piloto son personas mayores; esto no es un adorno.

## Velocidad

| Iteración | Puntos planeados | Puntos terminados | Observaciones |
|---|---|---|---|
| Entrega 1 (app 1.0.0) | 10,5 | 10,5 | Solo app móvil, sin servidor |
| Iteración 1 | | | |
| Iteración 2 | | | |
| Iteración 3 | | | |

Llene la tabla al cerrar cada iteración. Los puntos terminados de una iteración son la capacidad que se planea para la siguiente.
