# Arquitectura de Surco

Documento de referencia del equipo: qué estructura tiene el software, qué arquitectura sigue, en qué teoría se apoya
y dónde va cada código nuevo.

## 1. Panorama general

Surco es un sistema **cliente-servidor** con tres piezas que se despliegan por separado y un repositorio común:

```
surco/
├── backend/    API REST en Spring Boot + PostgreSQL
├── app/        aplicación móvil Flutter (Android, iOS)
├── tablero/    tablero web Flutter (navegador)
└── docs/       documentación del proyecto
```

La app móvil y el tablero web son **dos aplicaciones independientes**: cada una tiene su `pubspec.yaml`, su punto de
entrada, su propio `flutter build` y su propia batería de pruebas, y **no comparten una sola línea de código**. Lo
único que las une es el contrato HTTP del backend. Cada una lleva su propia copia del dominio, los casos de uso, el
cliente de la API, el estado y los estilos, de modo que un cambio en el tablero no puede romper la app ni al
contrario, y cualquiera de las dos podría sacarse del repositorio y seguir compilando sola.

- Los **clientes** (app y tablero) no tocan la base de datos: todo pasa por la API.
- El **servidor** (API) concentra las reglas y los datos que comparte la comunidad; es lo que hace posible que el precio
  que registra un productor lo vean los demás (HU-08).
- Tener las dos piezas en un mismo repositorio (*monorepo*) permite que una historia de usuario completa —que casi
  siempre toca app y API— quede en un solo commit y se pruebe junta en la integración continua.

## 2. Estilo arquitectónico

| Nivel | Estilo | Fundamento |
|---|---|---|
| Sistema | Cliente-servidor con API REST sobre HTTP | Fielding (2000) |
| Cada pieza | Arquitectura limpia en capas con regla de dependencia | Martin (2017) |
| Comunicación con el exterior | Puertos (interfaces) y adaptadores | Cockburn (2005) |
| Organización del código de negocio | Entidades, casos de uso y repositorios | Evans (2003) |

### La regla de dependencia
Es el corazón de la arquitectura limpia: **las dependencias apuntan siempre hacia adentro**. El código de negocio
(dominio) no sabe nada de la base de datos, de la web ni de la pantalla; son las capas externas las que dependen de él.
Se logra con el **principio de inversión de dependencias** (la D de SOLID, Martin, 2000): el dominio declara interfaces
—los *gateways*— y la infraestructura las implementa.

Consecuencia práctica: cambiar PostgreSQL por otra base de datos, o Flutter por otra interfaz, no obliga a tocar las reglas
del negocio.

## 3. El backend por capas

Ruta base: `backend/src/main/java/com/surco/api/`

La carpeta `infraestructure` conserva el nombre de la plantilla de arquitectura limpia con que arrancó el servidor
(no es ni «infraestructura» ni «infrastructure»). Se deja así a propósito: renombrarla mueve casi todos los archivos
del servidor y no cambia nada de lo que hace.

| Capa | Carpeta | Qué contiene | Ejemplo |
|---|---|---|---|
| Dominio | `domain/model` | Modelos del negocio y sus *gateways* (interfaces) | `Usuario`, `RegistroPrecio`, `Tendencia`, `RepositorioRegistroPrecio` |
| Dominio | `domain/usecase` | Un caso de uso por acción del sistema | `CasoUsoCrearCuenta`, `CasoUsoRegistrarPrecio`, `CasoUsoCrearProducto` |
| Aplicación | `application/config` | Arma el sistema: entrega a los casos de uso las implementaciones de sus gateways | `ConfiguracionCasosDeUso` |
| Infraestructura | `infraestructure/driver_adapters/jpa_repository` | Entidades JPA (`*Data`) y adaptadores que implementan los gateways | `AdaptadorRepositorioRegistroPrecio` |
| Infraestructura | `infraestructure/entry_points` | Controladores REST: reciben HTTP y llaman al caso de uso | `ControladorAutenticacion`, `ControladorPrecios` |
| Infraestructura | `infraestructure/security`, `encrypter` | Tokens JWT y cifrado BCrypt | `GeneradorTokenJwt`, `CifradorClavesBCrypt` |
| Infraestructura | `infraestructure/mapper`, `exception` | Conversión entidad ↔ dominio y errores en español | `MapeadorRegistroPrecio`, `ManejadorErrores` |

### Recorrido de "registrar un precio" (Figura 4 de la monografía)

1. `ControladorPrecios` recibe `POST /api/precios`, valida el formato de los datos y saca el id del productor del token.
2. Llama a `CasoUsoRegistrarPrecio`, que es Java puro.
3. El caso de uso pide el último precio a `RepositorioRegistroPrecio` (una **interfaz** del dominio), calcula la tendencia
   si el productor no la marcó y manda guardar.
4. Quien responde de verdad es `AdaptadorRepositorioRegistroPrecio`, en infraestructura, que usa Spring Data y PostgreSQL.
5. El controlador convierte el resultado en JSON.

El paso 3 es la clave: el caso de uso nunca supo que del otro lado había PostgreSQL. Por eso pasar de MySQL a
PostgreSQL no obligó a tocar un solo caso de uso.

## 4. Las dos aplicaciones Flutter

### Las capas que tiene cada una por dentro

Las dos aplicaciones están organizadas con las mismas capas, cada una con su propia copia dentro de su `lib/`:

| Capa | Carpeta | Qué contiene |
|---|---|---|
| Dominio | `domain/model` | `Producto`, `RegistroPrecio`, `Tendencia`, `Usuario`, `Sesion`, `ErrorApp`, `Catalogo`, `EstadisticaProducto`, `Filtros` |
| Dominio | `domain/gateways` | `RepositorioPrecios`, `RepositorioSesiones`, `RepositorioCatalogo` y, en la app, `AlmacenLocal`: lo que el cliente necesita del exterior |
| Dominio | `domain/usecase` | `ConsultarPrecios`, `RegistrarPrecio`, `IniciarSesion`, `CrearCuenta`, `ConsultarCatalogo`, `CrearProducto`, `ConsultarEstadisticas` y, en la app, `CorregirPrecio`, `BorrarPrecio` y `ConsultarAlertas` |
| Datos | `data/api` | `ClienteApi` (HTTP), `PreciosApi`, `SesionApi` y `CatalogoApi`, que implementan los gateways |
| Datos | `data/mapper` | JSON ↔ modelos del dominio (catálogo, precios y sesión) |
| Datos | `data/local` | Solo en la app: `AlmacenPreferencias`, que guarda los ajustes en el celular con `shared_preferences` |
| Estado | `estado/` | `EstadoPrecios`: lo que ven las pantallas; solo llama a casos de uso. En la app, además `Preferencias`: ajustes y productos seguidos |
| Interfaz | `ui/` | Tema, formatos de precio y fecha, iconos de producto, insignia de tendencia, chips y fondo |
| Aplicación | `dependencias.dart` | Arma las capas (equivale al `ConfiguracionCasosDeUso` del backend) |

Las dos copias ya no son idénticas: la app móvil tiene lo que el tablero no necesita —corregir y borrar un precio,
los avisos de cambio, los ajustes y los productos seguidos—, porque son aplicaciones independientes y cada una lleva
solo lo suyo. El tablero es de solo consulta y no sabe que eso existe.

El dominio es **Dart puro**: no importa Flutter ni el paquete HTTP. Por eso el texto y el ícono de cada tendencia
viven en `ui/tendencia_visual.dart` y no en el modelo.

### Lo que cada aplicación tiene de propio

`app/lib/presentation/` es la app móvil: el armazón con la barra de pestañas (`app.dart`) y las pantallas de inicio
(con los avisos de cambio de precio), precios (con los productos seguidos), detalle (con la comparación entre
mercados y el botón de compartir), «Lo mío» (corregir y borrar lo propio), registro, inicio de sesión y ayuda (con
los ajustes de letra grande y alto contraste).

`tablero/lib/` es la **versión web**, con las mismas pantallas de la app más el tablero (HU-10):
`pantalla_tablero.dart` con las gráficas y las tablas, la descarga a Excel (`libro_excel.dart`,
`exportacion.dart`) y la impresión (`impresion.dart`, `descargas.dart`). El tablero es una pestaña más de la
barra de abajo, junto a inicio, precios, registrar, reportes y ayuda.

Las dos aplicaciones **no comparten código**: cada una tiene su copia y solo las une el contrato de la API. Es la
misma decisión que se tomó al separarlas, y tiene un costo que conviene decir en voz alta: un cambio en una
pantalla hay que hacerlo dos veces. A cambio, ninguna se rompe por un cambio de la otra, y la web puede crecer
hacia la estadística sin arrastrar a la app del celular.

Lo único que la web no trae son los avisos por notificación (HU-13): en un navegador necesitan otra configuración
de Firebase, y quien está mirando la pantalla no necesita que le avisen. En la web las alertas se ven dentro de la
aplicación, en la pantalla de inicio.

La estadística (precio más alto, más bajo, promedio, mediana, variación, actividad por día y promedio por mercado) se
calcula en `ConsultarEstadisticas`, en el **dominio**, no en el widget: así se prueba sin Flutter y mañana puede
moverse al backend sin tocar la pantalla.

### Lo que cuesta la independencia

Hay que decirlo con franqueza: las dos aplicaciones tienen hoy el mismo dominio, los mismos casos de uso y el mismo
cliente de la API, **duplicados**. Son 2.156 líneas de código y 832 de pruebas que existen dos veces. Una regla de
negocio que cambie hay que cambiarla en los dos lados, y las pruebas de las dos aplicaciones avisan si una se queda
atrás.

Se eligió a propósito: a cambio, cada aplicación se entiende, se compila, se prueba y se despliega sin saber que la
otra existe, y ninguna versión del tablero puede romper la app que ya está instalada en los celulares. La alternativa
—un paquete Dart compartido por ruta— ahorra la duplicación pero acopla las dos aplicaciones en el mismo ciclo de
cambio. Ver [`decisiones-tecnicas.md`](decisiones-tecnicas.md).

### Recorrido de "guardar precio" en la app
Pantalla (`pantalla_registro`) → `EstadoPrecios` → `RegistrarPrecio` (caso de uso) → `RepositorioPrecios` (interfaz) →
`PreciosApi` → `ClienteApi` → API REST. La respuesta vuelve convertida en `RegistroPrecio` y el estado avisa a la pantalla.

## 5. Patrones de diseño que se usan

| Patrón | Dónde | Para qué |
|---|---|---|
| Repositorio / *gateway* | `domain/.../gateways` en ambas piezas | Aislar el negocio del almacenamiento y de la red (Evans, 2003) |
| Adaptador | `driver_adapters`, `data/api` | Traducir entre el mundo externo y el dominio (Cockburn, 2005) |
| Inyección de dependencias | `ConfiguracionCasosDeUso`, `dependencias.dart` | Un solo lugar decide qué implementación se usa; en pruebas se cambia por una falsa |
| Objeto de transferencia (DTO) y *mapper* | `entry_points`, `data/mapper` | Que el formato JSON no contamine los modelos del negocio |
| Observador | `EstadoPrecios` (`ChangeNotifier`) | Las pantallas se redibujan cuando cambian los datos (Gamma et al., 1995) |

## 6. Cómo se verifica la arquitectura

No basta con acordarla: se comprueba en cada *push* (integración continua).

| Prueba | Dónde | Qué garantiza |
|---|---|---|
| `ArquitecturaTest` (ArchUnit) | `backend/src/test` | El dominio no depende de Spring ni de JPA, y las capas no se saltan la regla de dependencia |
| `arquitectura_test.dart` | `app/test` y `tablero/test` | En cada aplicación: el dominio no importa Flutter, HTTP, datos ni interfaz, y ninguna pantalla habla con la capa de datos |
| Pruebas de casos de uso (JUnit + Mockito / gateways falsos) | ambos | Las reglas de negocio funcionan sin base de datos ni red |
| `IntegracionApiTest` (integración) | `backend/src/test` | La API completa funciona sobre el esquema real |
| `flujo_registro_test` (aceptación) | `app/test` | El recorrido del productor funciona de principio a fin |
| `tablero_test` (aceptación) | `tablero/test` | El tablero muestra las gráficas, la tabla y lo que se está registrando |
| `DocumentacionApiTest` | `backend/src/test` | La documentación OpenAPI se publica y describe los cuatro endpoints |

La forma de la batería de pruebas sigue la **pirámide de pruebas** (Cohn, 2009): muchas pruebas rápidas de dominio,
algunas de integración y pocas de recorrido completo. Se escriben antes que el código, como pide el **desarrollo guiado
por pruebas** (Beck, 2003), que es una de las prácticas de XP.

## 6.1 Documentación que nace del código

Para que la documentación no se desactualice, la mayor parte se genera desde el propio código:

| Qué | Cómo | Dónde queda |
|---|---|---|
| Documentación de la API (OpenAPI 3) | Automática al arrancar el backend | `/swagger-ui.html` para probarla y `/v3/api-docs` en JSON |
| Javadoc del backend | `./mvnw javadoc:javadoc` | `backend/target/reports/apidocs` |
| Documentación del código Dart | `dart doc .` en cada aplicación | `app/doc/api`, `tablero/doc/api` |
| Diccionario de datos | Escrito a partir de las migraciones de Flyway | [`diccionario-de-datos.md`](diccionario-de-datos.md) |

## 7. Por qué esta arquitectura para este proyecto

- **El piloto va a cambiar cosas.** Las pruebas con productores en los mercados van a pedir ajustes; con el negocio
  aislado, un cambio de pantalla o de base de datos no arrastra el resto.
- **Pruebas rápidas.** Las reglas se prueban en milisegundos, sin base de datos, así que se puede integrar varias veces al día.
- **Dos personas, un lenguaje claro.** "Esto es un caso de uso", "esto es un adaptador" evita discusiones sobre dónde
  poner cada cosa.
- **Coherencia con el anteproyecto**, que se compromete con arquitectura limpia (Martin, 2017) y API REST
  (Fielding, 2000).

## 8. Reglas para el equipo: ¿dónde pongo este código?

| Lo que voy a escribir | Va en |
|---|---|
| Una regla nueva del negocio | `domain/usecase` |
| Un dato nuevo del negocio | `domain/model` |
| Algo que necesite red o base de datos | Una interfaz en `gateways` y su implementación en infraestructura o `data` |
| Una consulta SQL o un endpoint | `infraestructure` (backend) |
| Una pantalla o un texto para el usuario | `presentation` (app) |

Dos señales de alerta: si en el dominio aparece un `import` de Spring, de JPA, de Flutter o de HTTP, algo se puso en la
capa equivocada; y si una pantalla llama directamente a `ClienteApi`, se está saltando el caso de uso. Las pruebas de
arquitectura fallan en ambos casos.

## Referencias

Beck, K. (2003). *Test-driven development: By example*. Addison-Wesley.

Cockburn, A. (2005). *Hexagonal architecture*. https://alistair.cockburn.us/hexagonal-architecture/

Cohn, M. (2009). *Succeeding with agile: Software development using Scrum*. Addison-Wesley.

Evans, E. (2003). *Domain-driven design: Tackling complexity in the heart of software*. Addison-Wesley.

Fielding, R. T. (2000). *Architectural styles and the design of network-based software architectures* [Tesis doctoral, University of California, Irvine].

Gamma, E., Helm, R., Johnson, R., & Vlissides, J. (1995). *Design patterns: Elements of reusable object-oriented software*. Addison-Wesley.

Martin, R. C. (2000). *Design principles and design patterns*. Object Mentor.

Martin, R. C. (2017). *Clean architecture: A craftsman's guide to software structure and design*. Prentice Hall.
