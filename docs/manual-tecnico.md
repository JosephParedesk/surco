# Manual técnico

Dirigido a quien tenga que instalar, ejecutar, mantener o continuar el desarrollo de Surco.
Cómo se publica en internet está en
[`despliegue.md`](despliegue.md).

## 1. Qué compone el sistema

| Componente | Tecnología | Carpeta | Dónde corre en producción |
|---|---|---|---|
| Aplicación móvil (Android) | Flutter 3.41.4 / Dart 3.11, minSdk 24 (Android 7.0) | `app/` | APK publicado en *Releases* de GitHub |
| Tablero web | Flutter 3.41.4 / Dart 3.11 (web) | `tablero/` | Vercel, sitio estático: https://surco.vercel.app |
| API REST | Spring Boot 4.1.1 / Java 21 (Eclipse Temurin) | `backend/` | Render, contenedor Docker |
| Base de datos | PostgreSQL 18 (18.6 en producción) | esquema en `backend/src/main/resources/db/migration` | Neon |
| Avisos con la app cerrada | Firebase Cloud Messaging (`firebase-admin` 9.9.0, `firebase_messaging` 16.7) | — | Google |
| Simulador de uso | Python 3.12 | `tools/simulador/` | GitHub Actions (`simulador.yml`) |

El tablero web ya no es solo el tablero: trae también las pantallas de la aplicación (precios, registrar, sesión,
mis reportes, ayuda) y, para las cuentas administradoras, el panel de **Monitoreo**. La aplicación móvil tiene la
pestaña **Administración** para crear cuentas y restablecer contraseñas.

Librerías principales: Spring Security con OAuth2 Resource Server (JWT HS256), Spring Data JPA, Flyway,
springdoc-openapi 3.1.1, ArchUnit 1.5.0 y H2 (solo pruebas) en la API; `fl_chart`, `http`, `shared_preferences`,
`share_plus` y `url_launcher` en los clientes.

La arquitectura de cada pieza está explicada en [`arquitectura.md`](arquitectura.md) y el detalle de las tablas en
[`diccionario-de-datos.md`](diccionario-de-datos.md).

## 2. Requisitos para desarrollar

| Herramienta | Versión | Para qué |
|---|---|---|
| JDK (Java) | 21 | Compilar y ejecutar la API |
| Flutter SDK | 3.41 o superior | Compilar la app |
| PostgreSQL | 18 (la misma de producción) | Base de datos (pgAdmin o `psql` para administrarla) |
| Python | 3.12 | Solo para el simulador de `tools/simulador` |
| Git | cualquiera reciente | Control de versiones |
| Android Studio o IntelliJ IDEA | reciente | Desarrollo y emulador |

Maven no se instala: el proyecto trae el *wrapper* (`backend/mvnw`).

## 3. Instalación y configuración

### 3.1 Base de datos
PostgreSQL no crea la base al conectarse, como sí hacía MySQL: hay que crearla una vez. Con `psql`, conectado
como el superusuario `postgres`:

```bash
psql -U postgres -f backend/crear-base-postgres.sql
```

Ese archivo crea el rol `surco_app` y la base `surco`, y pide la clave del rol sin mostrarla en
pantalla. En Windows `psql.exe` no queda en el PATH; está en `C:\Program Files\PostgreSQL\<versión>\bin`.

Las tablas y el catálogo los crea Flyway al arrancar la API. No se crean tablas a mano: **todo cambio de esquema se
hace con una migración nueva** (hoy van de `V1` a `V8`; la siguiente sería `V9__loquesea.sql`), nunca editando una
migración ya aplicada.

| Migración | Qué hace |
|---|---|
| V1 | Esquema base: usuario, cuenta de acceso, categoría, unidad, mercado, producto y registro de precio |
| V2 | Catálogo inicial |
| V3 | Productos que agrega la comunidad y palabras para sugerir el emoji |
| V4 | Catálogo ampliado |
| V5 | Constancia de la autorización de datos personales |
| V6 | Solo mercados de Valle Alto (retira Loma Verde, Río Claro y Corabastos) |
| V7 | Monitoreo de uso (`evento_uso`), calificaciones (`calificacion`) y la marca `es_admin` |
| V8 | `clave_envio` en `registro_precio`, única por productor: un precio guardado sin señal (HU-12) que se reenvía no queda dos veces |

> **Ojo: producción no es igual al esquema de las migraciones.** El 16 de octubre se agregó a mano el mercado
> «Corabastos (Bogotá)» (id 7) para cargar el boletín de precios de ese día. Una instalación nueva no lo tendrá. Si
> se queda, hay que crear la `V8`; si no, hay que retirarlo de producción.

### 3.2 Variables de entorno
Las claves no van en el código ni en el repositorio.

| Variable | Obligatoria | Descripción |
|---|---|---|
| `SPRING_DATASOURCE_PASSWORD` | sí | Clave del usuario de PostgreSQL |
| `SPRING_DATASOURCE_USERNAME` | no | Usuario de PostgreSQL; por defecto `surco_app` |
| `SPRING_DATASOURCE_URL` | no | Dirección completa de la base; por defecto la local. Es la que piden los servicios de alojamiento |
| `APP_JWT_SECRETO` | sí en producción | Texto aleatorio de 32 caracteres o más para firmar los tokens. Si falta, se genera uno temporal y las sesiones se pierden al reiniciar |
| `APP_CORS_ORIGENES` | sí en producción | Orígenes que pueden llamar a la API, separados por coma (en producción, el dominio de Vercel) |
| `APP_REGISTRO_ABIERTO` | no | `false` por defecto: nadie crea su propia cuenta; las crea un administrador (ver sección 6) |
| `APP_POOL_MAXIMO` | no | Conexiones máximas a la base; 5 por defecto. El pool suelta las ociosas a los 30 s para que Neon pueda suspenderse |
| `APP_KEEPALIVE_URL` | no | Dirección pública de `/api/salud`. Si se define, la API se llama a sí misma para que Render no la duerma |
| `APP_KEEPALIVE_CADA_MS`, `APP_KEEPALIVE_DESDE_HORA`, `APP_KEEPALIVE_HASTA_HORA`, `APP_KEEPALIVE_ZONA` | no | Por defecto cada 600 000 ms (10 min), de 6 a 22, hora de `America/Bogota` |
| `FCM_CREDENCIALES` | no | Ruta al JSON de la cuenta de servicio de Firebase. Vacío = avisos con la app cerrada apagados |
| `PORT` | no | Puerto; Render lo define solo. En desarrollo, 8081 |

En Windows se guardan con `setx NOMBRE "valor"` y hay que reabrir el IDE para que las tome.

## 4. Ejecución en desarrollo

```bash
cd backend && ./mvnw spring-boot:run     # API en http://localhost:8081
```

```bash
cd app     && flutter run               # aplicación móvil en el emulador o el celular
cd tablero && flutter run -d edge       # tablero web en el navegador
```

Para un celular físico en la misma red wifi: `flutter run --dart-define=API_URL=http://IP-DEL-PC:8081`, con la red
marcada como **privada** en Windows y el puerto 8081 abierto en el firewall.

En este computador de desarrollo el puerto 8080 está ocupado por el servicio NAT de VMware; por eso la API usa el 8081
(`server.port` en `application.properties`).

## 5. Documentación que se genera desde el código

| Qué | Cómo se genera | Dónde queda |
|---|---|---|
| Documentación de la API (OpenAPI/Swagger) | Automática al arrancar la API | http://localhost:8081/swagger-ui.html (página para probar) y http://localhost:8081/v3/api-docs (JSON) |
| Javadoc del backend | `cd backend && ./mvnw javadoc:javadoc` | `backend/target/reports/apidocs/index.html` |
| Documentación del código Dart | `dart doc .` dentro de `app/` o de `tablero/` | `app/doc/api/index.html`, `tablero/doc/api/index.html` |

## 6. Endpoints de la API

| Método y ruta | Sesión | Descripción |
|---|---|---|
| `GET /api/salud` | No | Señal de vida; responde sin consultar la base de datos |
| `POST /api/auth/registro` | No | Registro abierto. **Cerrado en producción** (`APP_REGISTRO_ABIERTO=false`): responde 403 |
| `POST /api/auth/login` | No | Inicia sesión (`telefono`, `clave`) y devuelve el token; cinco fallos bloquean el celular 15 minutos |
| `GET /api/catalogo` | No | Catálogo: productos, categorías, mercados y unidades |
| `GET /api/precios[?productoId=]` | No | Últimos 500 precios, más recientes primero |
| `POST /api/precios` | Sí | Registra un precio; el autor sale del token. Con `claveEnvio` (HU-12), si esa clave ya llegó devuelve el mismo precio en vez de guardarlo otra vez; con `vendidoEn` queda con la hora en que se guardó en el celular (una futura se toma como ahora; una de hace más de 7 días responde 400) |
| `PUT /api/precios/{id}` | Sí | Corrige el valor (y la flecha) del mismo precio, sin crear otro; 403 si es de otra persona |
| `DELETE /api/precios/{id}` | Sí | Borra un precio propio; 403 si es de otra persona, 404 si ya no existe |
| `POST /api/productos` | Sí | Agrega un producto al catálogo; si ya existe con ese nombre devuelve el existente |
| `POST /api/eventos` | No | Lote de hasta 50 eventos de uso (202). Se descarta la fecha del teléfono si es futura o de hace más de 7 días |
| `POST /api/calificaciones` | No | Calificación de 1 a 5 estrellas de una función, con comentario opcional |
| `POST /api/admin/cuentas` | Administrador | Crea la cuenta de un productor; exige la constancia de la autorización firmada |
| `GET /api/admin/cuentas` | Administrador | Lista las cuentas con su autorización y cuántos precios ha reportado cada una |
| `PUT /api/admin/cuentas/{id}/clave` | Administrador | Pone una contraseña nueva |
| `DELETE /api/admin/precios/{id}` | Administrador | Borra cualquier precio mal digitado |
| `GET /api/admin/metricas` | Administrador | Resumen del monitoreo de los últimos 7, 30 o 90 días (30 por defecto) |

El permiso de administrador es la columna `es_admin` del usuario y **se consulta en cada petición**: no viaja en el
token, porque un token dura 30 días. Para volver administradora una cuenta se marca en la base:
`UPDATE usuario SET es_admin = true WHERE telefono = '3XXXXXXXXX';`

Los errores se devuelven siempre como `{"mensaje": "..."}` en español, listos para mostrar en la app.
Los códigos que usa la API son 200/201/204 (bien), 400 (datos inválidos), 401 (sin sesión o credenciales
incorrectas), 403 (el precio es de otra persona, no es administrador o el registro está cerrado), 404 (ese precio ya no existe), 409 (celular ya registrado) y
429 (demasiados intentos de inicio de sesión).

### Registro sin señal (HU-12)

Cómo funciona por dentro, para quien tenga que tocarlo:

- **Dónde esperan los precios.** En el celular, con `shared_preferences`, bajo la llave `precios_sin_senal`
  (`PreciosSinSenal`, en `app/lib/domain/usecase/`). Cada uno guarda quién lo registró, los ids de producto, mercado
  y unidad, el precio, la tendencia, la hora y su clave.
- **Cuándo se envían.** Al abrir la app, al iniciar sesión, cada 45 segundos mientras está abierta y al volver a
  ella. Solo salen los de quien tiene la sesión abierta.
- **Qué cuenta como «sin señal».** `SinConexionException`: no se llegó al servidor o respondió 5xx (por ejemplo,
  Render despertando). El precio se queda esperando. Un 4xx no se reintenta: el precio sale de la cola y se le
  avisa al productor por qué.
- **Sin duplicarse.** La clave (UUID v4) se crea al primer intento, no al guardar en la cola. Si el servidor guardó
  y la respuesta se perdió, el reenvío lleva la misma clave y el servidor devuelve el que ya tenía
  (`registro_precio.clave_envio`, único por productor, migración V8). El índice único cubre también dos reenvíos
  que lleguen a la vez.
- **Abrir sin señal.** `CatalogoApi` guarda una copia del último catálogo bajo la llave `catalogo_copia`; sin
  señal se usa esa copia, para poder elegir el producto.
- **Solo en la app móvil.** El tablero comparte el código de la API y del dominio, pero no arma la cola: en el
  computador, sin internet, muestra el error como antes.

## 7. Pruebas

```bash
cd backend && ./mvnw test     # 118 pruebas: unitarias, integración, arquitectura y documentación
cd app     && flutter test    # 161 pruebas: casos de uso, registro sin señal, estadística, alertas, filtros, ajustes, datos personales, arquitectura y los recorridos del productor
cd tablero && flutter test    # 160 pruebas: las mismas de dominio, más el tablero de principio a fin, monitoreo, filtros, orden y descargas
```

Las mismas pruebas corren en GitHub Actions en cada *push* (`.github/workflows/ci.yml`), que además **compila las dos
aplicaciones** como se entregan: el APK de la app y el sitio del tablero. Compilar importa, porque `flutter analyze` y
`flutter test` no empaquetan nada: un asset mal declarado en el `pubspec` o un plugin de Android que no resuelve pasan
el análisis y las pruebas, y solo revientan el día que uno va a sacar el APK. Si algo falla, no se integra el cambio.

Conteo del 31 de octubre de 2026: 439 pruebas, todas pasan. Las de integración de la API corren sobre **H2 en
memoria en modo PostgreSQL**, al que Flyway le aplica las mismas migraciones que a producción; no corren contra un
PostgreSQL real (`backend/src/test/resources/application-test.properties`).

**`google-services.json` en GitHub Actions.** Firebase necesita `app/android/app/google-services.json` para
compilar el APK, y ese archivo no se sube al repositorio. `ci.yml` y `release.yml` lo escriben a partir del secreto
`GOOGLE_SERVICES_JSON` (*Settings → Secrets and variables → Actions*) antes de compilar. Entre el 18 y el 30 de
octubre el APK no compiló en GitHub por faltar ese secreto; desde el 30 de octubre los tres trabajos pasan.

El detalle de qué cubre cada prueba está en [`xp/03-tarjetas-crc-y-pruebas.md`](xp/03-tarjetas-crc-y-pruebas.md).

## 8. Compilar para entregar

```bash
cd app     && flutter build apk --release --dart-define=API_URL=https://URL-DEL-SERVIDOR
cd tablero && flutter build web --release --dart-define=API_URL=https://URL-DEL-SERVIDOR
                                          # el tablero web (HU-10) queda en tablero/build/web
cd backend  && ./mvnw clean package        # genera backend/target/backend-0.0.1-SNAPSHOT.jar
```

El `.jar` se ejecuta con `java -jar backend-0.0.1-SNAPSHOT.jar`, con las variables de entorno configuradas.

**Publicar el tablero** son dos pasos: `vercel --prod` desde `tablero/build/web` y luego
`vercel alias set <dirección nueva> surco.vercel.app`, porque la dirección pública está asignada a mano y
el primer comando no la mueve. El detalle está en [`despliegue.md`](despliegue.md).

### Cambiar la dirección del servidor sin reinstalar

Mientras el servidor no tenga una dirección fija, el equipo puede apuntar la app a otra desde la
propia aplicación: **Ayuda → Dirección del servidor**. El apartado solo aparece cuando la sesión es
la de la cuenta de soporte, que se define al compilar:

```bash
flutter build apk --dart-define=TELEFONO_SOPORTE=3001234567
```

No es una medida de seguridad —quien tenga el APK puede abrirlo y ver ese número—, sino una puerta
de mantenimiento: evita que un productor cambie la dirección sin querer. La dirección queda
guardada en el celular y la siguiente consulta ya sale para allá, sin reiniciar la aplicación.

> **Ojo con el arranque.** Si la dirección con la que se instaló la app no responde, no se puede
> iniciar sesión y por lo tanto tampoco llegar a este apartado. La dirección de fábrica
> (`--dart-define=API_URL=...`) tiene que ser una que funcione.

### Probar la app en un celular conectado por USB

El túnel de `adb` evita tener que abrir el puerto en el firewall de Windows:

```bash
adb reverse tcp:8081 tcp:8081
cd app && flutter build apk --debug --dart-define=API_URL=http://localhost:8081
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

Se compila en modo **depuración** a propósito: la versión de entrega solo habla `http` con
`localhost` y el emulador (`configuracion_de_red.xml`), así que contra la IP del computador no
funcionaría. Para usar el celular sin cable hay que compilar con la IP del computador y **abrir el
puerto en el firewall de Windows**, con PowerShell como administrador:

```powershell
New-NetFirewallRule -DisplayName "Surco API 8081" -Direction Inbound -Protocol TCP -LocalPort 8081 -Action Allow
```

### Mostrar la aplicación sin servidor

Para una demostración o para tomar capturas, las dos aplicaciones pueden correr contra un servidor
falso con datos simulados, sin levantar la API ni PostgreSQL:

```bash
cd tablero && flutter run -d chrome -t lib/main_demo.dart   # el tablero web
cd app     && flutter run -t lib/main_demo.dart             # la app móvil
```

Las dos usan la misma simulación: quince productos de los que tienen dibujo propio, los cinco
mercados de Valle Alto, diez personas reportando y tres semanas de precios, con una semilla fija
para que la pantalla salga igual en cada corrida.

### Entregar una versión de la app

No hace falta compilar a mano para entregar: al subir una etiqueta, GitHub compila el APK y lo publica en la pestaña
*Releases* del repositorio, listo para descargar desde el celular (`.github/workflows/release.yml`).

```bash
# 1. Subir la versión en app/pubspec.yaml, por ejemplo: version: 1.2.0+3
# 2. Etiquetar y empujar
git tag v1.2.0
git push origin v1.2.0
```

La etiqueta y la versión del `pubspec` tienen que decir lo mismo; si no, la entrega falla a propósito. El motivo es
que Android se guía por el número que trae el APK y no por el nombre de la etiqueta: con versiones distintas, los
celulares no verían la nueva como una actualización.

La dirección del servidor sale de la variable `API_URL` del repositorio (*Settings → Secrets and variables →
Actions → Variables*). Mientras esté vacía, el APK apunta a la dirección por defecto, que sirve para el emulador pero
no para un celular de verdad.

> **Firma.** Hoy el APK se firma con las claves de depuración, que es lo que trae la plantilla de Flutter. Instala
> bien, pero conviene crear un *keystore* propio y guardarlo como secreto antes del piloto: con las claves de
> depuración, cambiar de computador obliga a desinstalar y volver a instalar, y el productor pierde la sesión.

## 9. Antes de publicar el servidor en internet

| | Qué | Cómo quedó |
|---|---|---|
| 1 | Orígenes permitidos (CORS) | **Hecho.** Solo los de `APP_CORS_ORIGENES`; en el servidor se define con el dominio real |
| 2 | La app no habla http con servidores de internet | **Hecho.** `configuracion_de_red.xml` solo permite http contra `localhost` y `10.0.2.2` |
| 3 | Límite de intentos fallidos | **Hecho.** Cinco intentos por celular cada quince minutos |
| 4 | Autorización de datos personales (HU-09) | **Hecho.** Se exige al crear la cuenta y queda registrada con fecha |
| 5 | Servir la API por **https** | **Hecho.** Render la sirve por https |
| 6 | `APP_JWT_SECRETO` propio del servidor | **Hecho.** Definido en Render, distinto del de desarrollo |
| 7 | Respaldos de la base de datos | Parcial: antes de un cambio grande se crea una rama de respaldo en Neon (por ejemplo, `respaldo-antes-de-borrar-previo-16oct`) o un `pg_dump` local. No hay respaldo programado |
| 8 | Registro abierto cerrado | **Hecho.** Las cuentas las crea un administrador con la autorización firmada en papel |

Las variables que hay que definir en el servidor:

```bash
APP_CORS_ORIGENES=https://EL-DOMINIO-DEL-TABLERO
APP_JWT_SECRETO=<al menos 32 caracteres, distinto del de desarrollo>
SPRING_DATASOURCE_URL / SPRING_DATASOURCE_USERNAME / SPRING_DATASOURCE_PASSWORD
```

## 10. Simulador de uso (`tools/simulador`)

Script de Python que genera actividad contra la API: cuentas, precios y eventos de uso. Se hizo para la exposición
previa y **todo lo que escribe es simulado**: no sirve como resultado del piloto.

- Corre ocho veces al día en GitHub Actions (`.github/workflows/simulador.yml`), con los secretos `SIM_CLAVE` y
  `SIM_PRODUCTORES`. Para apagarlo: *Actions → Simulador → Disable workflow*.
- La lista de personas está en `tools/simulador/productores.json`, que **no se sube al repositorio** porque tiene
  nombres y celulares reales. En GitHub va en el secreto `SIM_PRODUCTORES`.
- `configurar_claves.ps1` pide las contraseñas sin mostrarlas y las guarda en variables de entorno y en GitHub.
- Contra un servidor que no sea `localhost` exige `--permitir-remoto`.

## 11. Problemas frecuentes

| Síntoma | Causa y solución |
|---|---|
| `password authentication failed for user` al arrancar la API | La variable `SPRING_DATASOURCE_PASSWORD` no coincide con la clave de PostgreSQL, o el IDE se abrió antes de definirla |
| `Unknown database 'surco'` | No se creó la base; la URL incluye `createDatabaseIfNotExist=true`, pero el usuario debe tener permiso para crearla |
| `Port 8081 was already in use` | Ya hay otra instancia de la API corriendo |
| `Found multiple @SpringBootConfiguration` | Quedaron clases compiladas viejas: `./mvnw clean` |
| La app dice "No hay conexión con el servidor" | La API no está corriendo, la IP cambió, la red está marcada como pública o el firewall bloquea el puerto |
| IntelliJ muestra carpetas que ya no existen | **File → Reload All from Disk** y recargar Maven |
| La primera consulta del día tarda casi un minuto | Render durmió el servicio. El latido lo mantiene despierto de 6 a 22, pero no lo despierta |
| GitHub Actions falla en `processReleaseGoogleServices` | El secreto `GOOGLE_SERVICES_JSON` está vacío o se borró (ver sección 7) |
| Publiqué el tablero con `vercel --prod` y la página sigue igual | `surco.vercel.app` está asignada a mano a una publicación y `vercel --prod` no la mueve. Falta `vercel alias set <dirección nueva> surco.vercel.app` (ver [`despliegue.md`](despliegue.md)) |
| `El token '&&' no es un separador de instrucciones válido` | PowerShell 5.1 no acepta `&&`: separe los comandos con `;` |
| La gráfica «Precio por mercado» deja fuera algunos precios | A propósito: usa una sola unidad, la más reportada, para no mezclar el bulto con el kilo. Filtre por la otra unidad para verla |

## 12. Convenciones para seguir programando

- **Idioma:** todo en español (clases, métodos, variables, comentarios y pruebas), salvo los nombres propios de los
  frameworks (`build`, `onTap`, `getId`, anotaciones de Spring).
- **Dónde va cada cosa:** ver la tabla de la sección 8 de [`arquitectura.md`](arquitectura.md).
- **Commits:** `tipo(HU-xx): qué cambió`, con coautoría cuando se programa en pareja (`git commit-joseph` o
  `git commit-ana`).
- **Pruebas primero** (TDD) y ninguna funcionalidad se integra sin su prueba.
- **Deuda técnica:** se marca en el código con un comentario que diga qué se simplificó y cuándo hay que resolverlo.
  La más grande hoy: el tablero copia cerca de 40 archivos de dominio y datos de la app; un cambio en uno hay que
  repetirlo en el otro hasta que se saquen a un paquete Dart compartido.
