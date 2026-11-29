# Tarjetas CRC y pruebas

## Tarjetas CRC (Clase – Responsabilidades – Colaboradores)

En XP las tarjetas CRC reemplazan el diseño detallado por adelantado. Se hacen en papel, en pareja, al planear cada historia,
y se actualizan cuando el código cambia. Estas corresponden al código de la versión 1.0.0 y al diagrama de clases (figura 2).

| Clase | Responsabilidades | Colaboradores |
|---|---|---|
| **Producto** (app, `domain/model/producto.dart`) | Conocer su nombre, emoji, categoría y unidad en que suele venderse | Categoria, Unidad |
| **Categoria** | Agrupar productos para filtrar (Tubérculos, Frutas, Hortalizas, Café y granos, Flores) | Producto |
| **Mercado** | Identificar el mercado donde se vendió | RegistroPrecio |
| **Unidad** | Nombrar la medida de venta en singular y plural (kilo, libra, canastilla, bulto, arroba) | Producto, RegistroPrecio |
| **RegistroPrecio** (app, `domain/model/registro_precio.dart`) | Guardar precio, producto, mercado, unidad, tendencia, quién lo reportó y cuándo | Producto, Mercado, Unidad, Tendencia |
| **Tendencia** | Decir si el precio subió, bajó o quedó igual; su texto e ícono viven en presentación | RegistroPrecio |
| **Usuario** y **Sesion** (app, `domain/model`) | Conocer al productor con sesión y su token | EstadoPrecios |
| **ConsultarPrecios / RegistrarPrecio / IniciarSesion / CrearCuenta** (app, `domain/usecase`) | Las reglas de la app: traer precios, ordenar el último por producto, exigir sesión y precio válido, limpiar el celular | RepositorioPrecios, RepositorioSesiones (gateways) |
| **PreciosApi / SesionApi / ClienteApi** (app, `data/api`) | Implementar los gateways hablando HTTP con la API y traducir los errores | Mappers, API REST |
| **EstadoPrecios** (app, `presentation/state/estado_precios.dart`) | Guardar el estado que ven las pantallas (precios, sesión, carga, error) llamando a los casos de uso | Casos de uso |
| **CasoUsoCrearCuenta** (backend, `domain.usecase`) | Rechazar celulares repetidos; guardar el usuario con la clave cifrada; devolver la sesión | RepositorioCuentaAcceso, CifradorClaves, GeneradorToken (gateways) |
| **CasoUsoIniciarSesion** (backend, `domain.usecase`) | Validar celular y clave con un único error para ambos casos; devolver la sesión | RepositorioCuentaAcceso, CifradorClaves, GeneradorToken |
| **CasoUsoRegistrarPrecio** (backend, `domain.usecase`) | Calcular la tendencia si no viene; guardar el precio con autor y fecha | RepositorioRegistroPrecio, Tendencia, Clock |
| **CasoUsoConsultarPrecios** (backend, `domain.usecase`) | Listar los últimos 500 (o los de un producto) con el nombre de quien reportó | RepositorioRegistroPrecio, RepositorioUsuario |
| **Adaptadores JPA** (backend, `infraestructure.driver_adapters`) | Implementar los gateways con Spring Data y PostgreSQL; convertir entidades con los mappers | Entidades `*Data`, mappers |
| **ControladorAutenticacion / ControladorPrecios** (backend, `infraestructure.entry_points`) | Validar la petición HTTP, llamar al caso de uso y armar la respuesta JSON; el autor sale del token | Casos de uso |
| **MarcoApp** (app, `presentation/app.dart`) | Mostrar encabezado y barra inferior; decidir qué pantalla ver; exigir sesión antes de registrar | EstadoPrecios, pantallas |
| **PantallaRegistro** (app, `presentation/screens`) | Guiar el registro en 3 pasos y confirmar el guardado | EstadoPrecios, catálogo |
| **PantallaDetalleProducto** (app, `presentation/screens`) | Resumir, graficar por mercado y filtrar el historial de un producto | EstadoPrecios |

> La estructura completa por capas, con su fundamento teórico, está en [`docs/arquitectura.md`](../arquitectura.md).

## Pruebas unitarias y de integración (automáticas)

Se ejecutan en cada push en GitHub Actions (integración continua): `flutter test` en `app/` y en `tablero/`, y `./mvnw test` en `backend/` para la API.
Las rutas de las tarjetas CRC de la app son relativas a `app/lib/`. El tablero web tiene su propia copia de las mismas clases de dominio.

### App — `app/test/estado_precios_test.dart`

La app se prueba contra un backend falso (`app/lib/pruebas/api_falsa.dart`) que responde igual que la API real.

| Prueba | Historia |
|---|---|
| Precio con puntos de miles (`$38.000`, `$1.250.000`) | HU-01, HU-02 |
| Fecha relativa en español (`Hoy, 7:55 a. m.`, `Ayer`, `3 sep`) | HU-02, HU-03 |
| Trae los precios del servidor con fecha local y tildes intactas; ignora productos que la app no conoce | HU-01, HU-08 |
| Sin conexión deja un mensaje y no rompe la app | HU-08 |
| Iniciar sesión correcto e incorrecto; limpia espacios del celular | HU-05 |
| Crear cuenta muestra el mensaje del servidor si el celular ya existe | HU-06 |
| Sin sesión no se puede registrar | HU-04 |
| Envía el token y los id; el precio queda primero a nombre de quien reporta | HU-04, HU-08 |
| **Lo que registra un celular lo ve otro celular al actualizar** | HU-08 |
| Si el servidor rechaza el token, cierra la sesión | HU-05 |

Además, `app/test/casos_de_uso_test.dart` prueba los casos de uso con gateways falsos, sin red ni Flutter:
que se pida el último precio por producto y el historial de uno solo, que sin sesión o con precio en cero no se llame
al servidor, y que el celular se limpie antes de enviarlo. `app/test/arquitectura_test.dart` revisa que el dominio
de la app no importe Flutter, HTTP ni la capa de datos.

`tablero/test/estadisticas_test.dart` prueba la estadística del tablero web (HU-10), también sin Flutter:

| Qué comprueba | Historia |
|---|---|
| Cuenta los reportes y encuentra el precio más bajo, el más alto (cada uno con su fecha y su mercado), el último y el promedio | HU-10 |
| Ordena los productos del promedio más alto al más bajo | HU-10 |
| No mezcla unidades distintas del mismo producto: "Papa por bulto" y "Papa por canastilla" son filas separadas | HU-10 |
| Responde cuál es el producto más caro y el más barato **de una categoría** (la fruta más cara, por ejemplo) | HU-10 |
| Responde cuál varía más de precio entre mercados y días | HU-10 |
| Calcula el promedio por mercado de un producto (dónde se paga mejor) | HU-10 |
| Sin registros no falla: devuelve listas vacías y nulos | HU-10 |
| Cuenta cuántas **personas distintas** reportaron, no solo cuántos reportes | HU-10, HU-11 |
| La **mediana** no se deja llevar por un precio mal digitado, el promedio sí | HU-11 |
| Marca el precio disparatado como **atípico** en vez de borrarlo | HU-11 |
| Con menos de seis reportes no señala nada como atípico | HU-11 |
| Con pocos reportes el precio que se muestra es la mediana | HU-11 |
| El **periodo** (última semana, último mes, rango escogido) deja por fuera lo que no corresponde | HU-10 |
| La **variación semanal** compara esta semana con la anterior, y no inventa un número si falta una | HU-10 |
| El **mapa de calor** da el precio de cada producto en cada mercado | HU-10 |

### Backend — pruebas unitarias con JUnit 5 y Mockito

Se prueban los **casos de uso del dominio** aislados: sus gateways (repositorios, cifrado de claves, generador de
tokens) se reemplazan por objetos simulados (*mocks*) con `@Mock` / `@InjectMocks`, y se verifica con `verify` y
`ArgumentCaptor` qué se guardó y qué no se llamó. Como el dominio es Java puro, no usan base de datos ni levantan
Spring, por eso tardan milisegundos.

| Clase de prueba | Qué comprueba | Historia |
|---|---|---|
| `CasoUsoCrearCuentaTest` | Guarda el usuario (nombre sin espacios) con la clave cifrada, nunca la plana, y devuelve la sesión | HU-06 |
| `CasoUsoCrearCuentaTest` | Celular repetido: error `CELULAR_REGISTRADO` y no cifra, no guarda ni emite token | HU-06 |
| `CasoUsoIniciarSesionTest` | Clave correcta devuelve la sesión; clave incorrecta da `CREDENCIALES_INVALIDAS` sin token | HU-05 |
| `CasoUsoIniciarSesionTest` | Celular no registrado da el mismo error (no revela qué celulares existen) | HU-05 |
| `CasoUsoRegistrarPrecioTest` | Sin tendencia la calcula contra el último precio; guarda autor y fecha (reloj fijo) | HU-04, HU-08 |
| `CasoUsoRegistrarPrecioTest` | Primer precio queda IGUAL; si el productor marca la tendencia, se respeta | HU-04 |
| `CasoUsoConsultarPreciosTest` | Sin producto pide los últimos 500 con el nombre de quien reportó; con producto consulta solo ese historial | HU-01, HU-03, HU-08 |
| `TendenciaTest` | Tabla de casos (parametrizada): sube, baja, igual y sin precio anterior | HU-04 |
| `ManejadorErroresTest` | Validación, reglas de negocio (409/401) y datos inexistentes salen como `{"mensaje": ...}` en español | HU-04 a HU-06 |

Mockito se carga como agente de Java (`-javaagent` en `maven-surefire-plugin`), como recomienda su documentación desde JDK 21.

### Backend — pruebas de integración

`IntegracionApiTest` levanta la API completa con H2 (en modo PostgreSQL) y el esquema real de Flyway. `ArquitecturaTest` verifica con
**ArchUnit** las reglas de la arquitectura limpia: la infraestructura y la aplicación no son usadas por el dominio, el
dominio no depende de Spring ni de JPA, y los casos de uso solo hablan con el exterior a través de los gateways.

| Prueba | Historia |
|---|---|
| Crear cuenta no repite celular (409) | HU-06 |
| Crear cuenta valida celular y contraseña (400 con mensaje en español) | HU-06 |
| Iniciar sesión: clave incorrecta (401) y correcta (token) | HU-05 |
| Registrar precio exige sesión y rechaza tokens falsos (401) | HU-04, HU-05 |
| Precio registrado lo ven todos sin sesión, más reciente primero; tendencia calculada o enviada | HU-04, HU-08 |
| Rechaza precio en cero y productos que no existen (400) | HU-04 |
| Las capas respetan la arquitectura limpia (ArchUnit) | Arquitectura |
| La documentación OpenAPI se publica y describe los cuatro endpoints (`DocumentacionApiTest`) | Documentación |

**Regla del equipo (TDD):** para cada historia nueva se escribe primero la prueba que falla, luego el código mínimo que la hace
pasar y después se refactoriza. Un commit con código nuevo sin prueba no se integra.

## Pruebas de aceptación

### Automáticas

`app/test/flujo_registro_test.dart` recorre la app como un productor: abre la app, toca Registrar, se equivoca de contraseña, entra,
busca "hort", elige Hortensia, elige la Plaza de Mercado, escribe $10.000, marca Subió, guarda, ve "¡Precio guardado!" y
encuentra Hortensia en "Precios de hoy".

`tablero/test/tablero_test.dart` recorre el tablero web (HU-10) en una ventana ancha: comprueba que estén las
gráficas, el mapa de calor, la tabla —con la fecha y el mercado de los precios extremos, el cálculo usado y cuántas
personas reportaron— y la tabla en vivo; filtra por la categoría Flores y comprueba que el resumen diga "lo más caro de
flores" y que ya no aparezca la papa; acota el periodo a la última semana y comprueba que desaparezca lo más viejo; y
usa los botones de descargar e imprimir sin que la pantalla falle.

`app/test/precios_test.dart` comprueba que en la lista de la app cada precio muestre la variación frente a la semana
pasada (`+10 %`) y avise cuando el dato lleva más de una semana sin actualizarse.

### Con productores (formato para llenar en el mercado)

Una fila por tarea y por participante. No se ayuda al participante mientras intenta la tarea.

| Fecha | Mercado | Participante (código, sin nombre) | Tarea | ¿La completó? (sí / con ayuda / no) | Tiempo (s) | Errores | Comentario literal |
|---|---|---|---|---|---|---|---|
| | | P01 | Averiguar cuánto está la papa en la Plaza de Mercado | | | | |
| | | P01 | Registrar el precio al que vendió hoy | | | | |
| | | P01 | Decir qué significa la flecha naranja | | | | |

Al terminar, cada participante responde la **Escala de Usabilidad del Sistema (SUS)** de Brooke (1996), leída en voz alta si
es necesario. Un puntaje SUS mayor a 68 se considera por encima del promedio.

Cada problema encontrado se vuelve una tarjeta nueva (historia o defecto) en la columna "Por hacer" del tablero.
