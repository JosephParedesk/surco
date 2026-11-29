# Decisiones técnicas y su porqué

Guía de estudio para la sustentación. Cada decisión está planteada como la pregunta que puede hacer el jurado,
con la respuesta corta y los argumentos que la sostienen.

---

## 1. ¿Por qué Maven y no Gradle?

**Respuesta corta:** porque es el estándar en el ecosistema Spring Boot y el proyecto es pequeño, así que la ventaja
de Gradle (velocidad en proyectos grandes) no aplica.

- **Estándar del ecosistema:** el generador oficial de Spring Boot propone Maven, y la mayoría de la documentación y
  los ejemplos están en Maven. Para un equipo de dos, encontrar ayuda rápido vale más que optimizar el build.
- **Declarativo:** el `pom.xml` es XML, una lista de dependencias y plugins. Gradle usa un lenguaje de programación
  (Groovy o Kotlin) para describir el build, lo que agrega algo más que aprender y mantener.
- **Versiones administradas:** el POM padre de Spring Boot fija las versiones compatibles de todas las librerías. En el
  proyecto solo dos dependencias declaran versión propia (Swagger y ArchUnit).
- **No hay que instalar nada:** el proyecto incluye el *wrapper* (`mvnw`), igual que Gradle incluiría el suyo.
- **El tamaño del proyecto:** el backend compila y corre sus 118 pruebas en menos de un minuto. La compilación incremental
  y la caché de Gradle no cambian nada a esta escala.

**Matiz importante que conviene mencionar:** la app **sí usa Gradle** en su parte de Android, pero con **Kotlin DSL**
(`build.gradle.kts`, Gradle 8.14), porque así lo genera Flutter. Es decir, el proyecto usa la herramienta que cada
ecosistema tiene por convención. Si algún día se migrara el backend, lo coherente sería Gradle con Kotlin DSL, no con
Groovy, para no tener tres estilos de configuración distintos.

---

## 2. ¿Por qué arquitectura limpia y no un proyecto en capas tradicional (controlador–servicio–repositorio)?

- El piloto en los mercados va a pedir cambios; con el negocio aislado, cambiar una pantalla o la base de datos no
  arrastra las reglas.
- Permite probar las reglas **sin base de datos ni red**: las pruebas de los casos de uso corren en milisegundos.
- Es lo que promete el anteproyecto (Martin, 2017), así que el código y el documento coinciden.
- Se verifica sola: ArchUnit en el backend y una prueba de *imports* en la app fallan si alguien rompe la regla de
  dependencia.

**Costo que hay que reconocer:** más archivos y más indirección que un CRUD sencillo. Se justifica porque el sistema va
a seguir creciendo (tablero web, validación comunitaria, alertas).

---

## 3. ¿Por qué un solo repositorio con `backend/`, `app/` y `tablero/` y no varios repositorios?

- Una historia de usuario casi siempre toca la app y la API; en un repositorio queda en **un solo commit** y se prueba
  junta en la integración continua.
- La documentación del proyecto vive al lado del código.
- Para desplegar no estorba: tanto Vercel como Render o Railway permiten indicar la subcarpeta del proyecto.

---

## 4. ¿Por qué el tablero web en Flutter y no en React?

- Los modelos, los formatos y el cliente de la API ya estaban escritos en Dart: se pueden llevar tal cual al tablero
  en vez de volverlos a escribir en JavaScript.
- El equipo es de dos personas: un lenguaje menos que mantener (serían Java, Dart y JavaScript).
- Flutter compila a web desde el mismo código, así que el tablero es otra pantalla del mismo proyecto.

**Cómo quedó (HU-10):** el tablero es una **aplicación aparte** (`tablero/`), de solo consulta. Los cálculos
(precio más alto y más bajo con su fecha y mercado, promedio, mediana, variación y promedio por mercado) están en
`ConsultarEstadisticas`, en el **dominio**, no en el widget: se prueban sin Flutter y, si algún día conviene calcularlos
en el servidor por volumen de datos, se cambia el caso de uso sin tocar la pantalla. Se agrupa por producto **y
unidad** porque promediar bultos con kilos daría un número sin sentido.

**Y por qué no comparten código.** Durante un tiempo las dos aplicaciones dependieron de un paquete Dart común
(`nucleo/`) con el dominio, los casos de uso, el cliente de la API, el estado y los estilos. Funcionaba y evitaba la
duplicación, pero acoplaba las dos aplicaciones al mismo ciclo de cambio: tocar el núcleo para mejorar el tablero
obligaba a volver a probar y a volver a publicar la app móvil, que es la que ya está instalada en los celulares de los
productores. Se decidió **separarlas del todo**: cada una lleva su propia copia y no sabe que la otra existe. El precio
es la duplicación —2.156 líneas de código y 832 de pruebas por duplicado, y toda regla de negocio que cambie hay que
cambiarla dos veces—; la ganancia es que la app móvil queda estable y protegida de cualquier cosa que se haga en el
tablero. Las pruebas de las dos aplicaciones avisan si una copia se queda atrás de la otra.

---

## 5. ¿Por qué PostgreSQL? (antes era MySQL)

Los datos son claramente relacionales —usuarios, productos, mercados y precios con llaves foráneas, tal como los
muestra el modelo entidad-relación del anteproyecto—, así que la discusión nunca fue si una base relacional, sino
cuál.

El proyecto arrancó con **MySQL 8.0**, porque ya estaba instalado y es lo que se ve en la carrera. Se cambió a
**PostgreSQL** por una razón práctica: los servicios donde se puede alojar el piloto sin pagar ofrecen PostgreSQL
administrado y no MySQL. Seguir con MySQL obligaba a administrar el motor a mano en un servidor propio, que es
trabajo que este proyecto no puede sostener después de la sustentación.

El cambio costó poco, y eso es un resultado de la arquitectura, no suerte:

- No hay una sola consulta SQL escrita a mano en el código. Todo pasa por Spring Data y los gateways del dominio,
  así que el caso de uso nunca supo de qué motor se trataba.
- Las migraciones de Flyway sí eran de MySQL (`AUTO_INCREMENT`, `DATETIME(6)`, `MODIFY`) y hubo que reescribirlas en
  SQL estándar (columnas de identidad, `TIMESTAMP(6)`, `ALTER COLUMN`). Como la base de PostgreSQL arranca vacía, se
  reescribieron las migraciones existentes en vez de encadenar una más.
- Las pruebas de integración corren con **H2 imitando a PostgreSQL**, de modo que una migración que no sea portable
  rompe la construcción antes de llegar al servidor.

El esquema se sigue versionando con **Flyway**: cada cambio es una migración numerada, nunca un cambio a mano.

---

## 6. ¿Por qué tokens JWT y no sesiones con cookies?

- La API es **sin estado**: no guarda sesiones en memoria, así que puede reiniciarse o crecer a más servidores sin
  perder a los usuarios conectados.
- Un cliente móvil no maneja cookies con la misma naturalidad que un navegador; el token va en el encabezado
  `Authorization`.
- Las contraseñas se guardan cifradas con **BCrypt**, que aplica un costo de cálculo pensado para frenar ataques de
  fuerza bruta.

---

## 7. ¿Por qué ArchUnit y no Spring Modulith?

Al principio el backend estaba dividido en módulos (`cuentas`, `precios`) con Spring Modulith, que verifica que un
módulo no use las partes internas de otro. Al pasar a arquitectura limpia, la división pasó a ser por **capas**, y lo
que hay que verificar es la **regla de dependencia**, que es justo lo que hace ArchUnit. Son herramientas para
preguntas distintas: Modulith cuida los cortes verticales (temas de negocio) y ArchUnit, en este caso, los
horizontales (capas).

---

## 8. ¿Cómo se evita que el catálogo se llene de productos repetidos?

Desde la HU-14 cualquier productor con cuenta puede agregar un producto. El riesgo no es el ícono, sino que "Papa",
"papas" y "PAPAS" queden como tres productos distintos y los precios de uno solo se repartan entre ellos.

La solución tiene tres partes:

1. **Buscar antes de crear:** el buscador compara sin tildes, sin mayúsculas y en singular, así que "papas" encuentra
   "Papa". El botón de agregar solo aparece cuando de verdad no hay coincidencias.
2. **Unicidad en la base de datos:** cada producto guarda su `nombre_normalizado` con restricción de unicidad. Si
   alguien intenta crear uno que ya existe con otra escritura, el servidor devuelve el que ya estaba.
3. **Trazabilidad:** se guarda quién agregó cada producto y cuándo, por si hay que revisar algo después del piloto.

**Sobre el emoji:** el servidor lo propone comparando el nombre con una tabla de palabras conocidas (coincidencia
exacta, palabra contenida y parecido tolerando errores de escritura) y, si no reconoce nada, usa el emoji de la
categoría. El productor puede tocar otro en una cuadrícula. Se descartó escribir el emoji con el teclado (la gente
pega cualquier cosa) y usar un servicio de inteligencia artificial (dependencia externa y costo para un detalle
visual).

## 8.1 ¿Cómo se evita que un precio mal digitado dañe el tablero?

No se borra ningún dato: se le quita peso y se marca.

- **Mediana en vez de promedio cuando hay pocos reportes.** Con cuatro precios, uno escrito con un cero de más
  arruina el promedio; la mediana (el valor del medio) ni se entera. El tablero dice debajo de cada cifra si viene de
  la mediana o del promedio, para no esconder el criterio.
- **Marcar, no borrar.** Un precio que se sale de 1,5 veces el rango intercuartílico (la regla de caja y bigotes de
  Tukey) sale con la etiqueta "revisar". Puede ser un error de digitación, pero también un dato real raro —una helada,
  una escasez—, y el que decide eso es la comunidad, no el programa. La regla solo se aplica desde seis reportes:
  con menos, el propio dato raro corre los cuartiles y la regla deja de detectarlo.
- **Cuántas personas, no cuántos reportes.** Tres precios de tres vecinos distintos valen más que tres de la misma
  persona, así que la tabla muestra las dos cifras.
- **Frescura.** Un precio de hace nueve días no sirve para decidir hoy: sale marcado en naranja, en la app y en el
  tablero.

Esto es el primer paso de la HU-11 (validación comunitaria). Lo que falta —marcar un precio como "confirmado" cuando
otros vecinos reportan algo parecido— se decide en el taller con los productores.

## 8.2 ¿Por qué iconos de contorno y no emojis?

Los emojis se ven distinto en cada teléfono y en cada navegador (la papa de un Samsung no es la de un
iPhone ni la de Windows), tienen relleno de colores que choca con la interfaz sobria del resto, y en
una tabla con diez filas se vuelven ruido.

Ahora cada producto se dibuja con un **icono de contorno** (Phosphor Icons, estilo *regular*) del
color del producto. El emoji **no desaparece de la base de datos**: sigue siendo lo que el servidor
sugiere y lo que el productor escoge al crear un producto (HU-14); lo que cambia es que la pantalla
lo traduce a una figura (`ui/iconos_producto.dart`, en cada aplicación). Así no hubo que migrar datos y la
sugerencia automática de la HU-14 sigue funcionando igual.

Como ninguna librería de iconos tiene papa, cebolla o tomate, los **51 productos más comunes de la
región tienen su propio dibujo**, generado con IA en lotes de seis con un mismo prompt (línea de
contorno, sin relleno, del color natural del producto) y recortado con `tools/recortar_iconos.py`,
que separa cada cuadrícula en archivos sueltos, les quita el fondo y los deja de 256 × 256 px.

La app busca el dibujo por el **nombre normalizado** del producto (`papa.png`, `tomate-de-arbol.png`),
las mismas reglas que usa el catálogo para no duplicar productos. El que no tenga dibujo propio
—incluidos los que agregue la comunidad— cae en la figura de la librería según su emoji o su
categoría, así que nunca queda un hueco. Para agregar dibujos nuevos basta con otra tanda de
imágenes y volver a correr el script: no hay que tocar código.

## 9. ¿Por qué el backend usa el puerto 8081?

En el computador de desarrollo el 8080 está reservado por el servicio de red de VMware. Es una decisión de entorno, no
de arquitectura: en el servidor de producción puede volver a ser 8080 o el que exija el proveedor.

---

## 10. ¿Por qué todo el código está en español?

Los usuarios, el dominio (productos, mercados, precios) y el equipo hablan español; el código se lee como el problema
que resuelve. Se conservan en inglés únicamente los nombres que imponen los frameworks (`build`, `onTap`, `getId`, las
anotaciones de Spring) y los paquetes del andamiaje de arquitectura limpia.

---

## 11. ¿Por qué tantas pruebas automáticas?

- Es una práctica central de XP, la metodología declarada en el anteproyecto.
- Permiten refactorizar sin miedo: la reorganización por capas y el cambio de idioma se hicieron con las pruebas como
  red de seguridad, y por eso se puede afirmar que la API se comporta igual que antes.
- Sirven de documentación viva: los nombres de las pruebas describen las reglas del sistema.

Hoy son **70 en el backend** (unitarias con JUnit y Mockito, integración con H2, arquitectura con ArchUnit y
documentación) y **179 en el lado Flutter**: 105 en la app móvil y 74 en el tablero web. Como las dos aplicaciones son
independientes, cada una prueba su propia copia del dominio, de la estadística, de los filtros, del estado y de la
arquitectura, y además lo suyo: el recorrido del productor en la app y las gráficas y la tabla en el tablero. Corren en
cada *push* en GitHub Actions.

---

## 12. ¿Por qué Swagger si ya existe el manual técnico?

Porque la documentación de la API se genera desde el código y no se desactualiza: si cambia un endpoint, cambia la
documentación. El manual técnico explica el contexto (instalar, ejecutar, desplegar, mantener), que es algo que el
código no puede contar por sí solo.

---

## Cosas que conviene reconocer si las preguntan

Mostrar los límites del trabajo suele sumar más que ocultarlos. Están anotadas en el código con la marca `DEUDA:`:

1. **Los intentos fallidos se cuentan en la memoria del servidor:** con una sola instancia basta, pero si algún día
   la API corre en varias, cada una llevaría su propio contador y habría que moverlos a Redis o a PostgreSQL.
2. **Los precios se consultan sin paginar** (máximo 500): suficiente para el piloto, insuficiente a largo plazo.
3. **No hay límite para crear cuentas:** nada impide que alguien cree muchas. Queda para cuando haya un servidor
   público de verdad.
4. **Los productos que agrega la comunidad no tienen moderación:** cualquier cuenta puede crearlos. Queda
   registrado quién los creó y en las pruebas de campo se decide si hace falta revisarlos.
5. **El código original de la app se perdió** y la versión actual es una reconstrucción a partir del APK instalado,
   hecha el 12 de septiembre de 2026. Está dicho en el README y en el historial de Git.
