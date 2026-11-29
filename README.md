# Surco

Plataforma comunitaria para registrar y consultar precios agropecuarios en los mercados de
**Valle Alto**, un municipio agrícola ficticio. Los productores reportan desde el celular lo que les
pagan por su cosecha y todos ven el precio de hoy, su historia y hacia dónde va, para negociar mejor.

- **App móvil** (Flutter, Android/iOS): funciona sin señal, letra grande y alto contraste, avisos push
  cuando cambia el precio de lo que sigues.
- **Tablero web** (Flutter web): estadística, gráficas filtrables, descarga a Excel e impresión.
- **API** (Spring Boot, Java 21, arquitectura limpia verificada con ArchUnit) sobre PostgreSQL + Flyway.
- **CI/CD:** GitHub Actions analiza, prueba y compila las tres partes; cada etiqueta `v*` publica el APK.

**Autores:** Ana María Mendoza Moreno, Joseph Alejandro Paredes Gaitán ·
**Metodología:** Extreme Programming (XP) con tablero Scrumban — ver [`docs/xp`](docs/xp)

## Documentación

| Documento | Para qué |
|---|---|
| [Arquitectura](docs/arquitectura.md) | Estructura por capas, patrones y fundamentos teóricos |
| [Decisiones técnicas](docs/decisiones-tecnicas.md) | Por qué se eligió cada herramienta |
| [Manual técnico](docs/manual-tecnico.md) | Instalar, configurar, ejecutar, desplegar y mantener |
| [Diccionario de datos](docs/diccionario-de-datos.md) | Tablas, columnas y catálogo de la base de datos |
| [Artefactos XP](docs/xp) | Historias de usuario, plan de entregas, tarjetas CRC, prácticas |
| [Política de tratamiento de datos](docs/politica-de-tratamiento-de-datos.md) | Qué datos se guardan, para qué y qué derechos tiene el productor (HU-09) |

Cada *push* corre en GitHub Actions el análisis, las pruebas y la compilación de las dos aplicaciones; al subir una
etiqueta `v*`, el APK se compila y se publica en [Releases](https://github.com/JosephParedesk/surco/releases).

Documentación que se genera desde el código: la API en http://localhost:8081/swagger-ui.html (con el backend
corriendo), el Javadoc con `cd backend && ./mvnw javadoc:javadoc` y el de Dart con `dart doc .` dentro de `app/` o de `tablero/`.

## Decisiones de tecnología

| Componente | Tecnología |
|---|---|
| App móvil (Android/iOS) | Flutter |
| Tablero web (HU-10) | **Flutter web**, aplicación aparte e independiente de la app: solo las une la API |
| API REST (HU-08) | **Spring Boot 4.1** (Java 21) en [`backend/`](backend), con **arquitectura limpia** en capas `domain`, `application` e `infraestructure` (verificada con ArchUnit) |
| Base de datos | **PostgreSQL** (local con pgAdmin o `psql`); esquema versionado con Flyway |

## Estado actual

| Historia | Funcionalidad | Estado |
|---|---|---|
| HU-01 | Inicio con "Precios de hoy" sin iniciar sesión | Hecha |
| HU-02 | Precios con buscador y chips por producto | Hecha |
| HU-03 | Historial de un producto: gráfica por mercado, resumen y filtros | Hecha |
| HU-04 | Registrar un precio en 3 pasos (producto, mercado, precio) | Hecha |
| HU-05 / HU-06 | Iniciar sesión / crear cuenta con celular y contraseña | Hecha (contra la API). En el piloto las cuentas las crea un administrador: el registro abierto está cerrado |
| HU-07 | Ayuda en lenguaje sencillo | Hecha |
| HU-08 | Precios compartidos: API REST + PostgreSQL, la app lee y escribe en el servidor | Hecha: API en Render y base en Neon |
| HU-14 | Los productores agregan productos al catálogo, con emoji sugerido | Hecha |
| HU-10 | Tablero web: tabla estadística y gráficas filtrables por categoría | Hecha |
| HU-13 | Avisos de cambio de precio en los productos que sigue, dentro de la app y como notificación del celular (Firebase Cloud Messaging) | Hecha |
| HU-15 | Corregir o borrar un precio propio desde «Lo mío» | Hecha |
| HU-16 / HU-17 / HU-18 | Mis productos, compartir por WhatsApp, letra grande y alto contraste | Hecha |
| HU-09 | Autorización de tratamiento de datos al crear la cuenta (Ley 1581 de 2012) | Hecha |
| HU-11 | Validación comunitaria | Pendiente |
| HU-12 | Registrar sin señal | Hecha |

### Origen de este repositorio

El código fuente original de la versión 1.0.0 (compilada el 2026-09-03) no se conservó. Este repositorio es una
**reconstrucción hecha el 2026-09-12** a partir del APK instalado (estructura de archivos y textos recuperados de
`libapp.so`) y de las capturas de pantalla del documento de diagramas. El historial de Git empieza en esa fecha.

## Cómo ejecutar

### 1. Base de datos (una sola vez)

PostgreSQL no crea la base al conectarse: hay que crearla una vez. Conectados como el
superusuario `postgres`:

```bash
psql -U postgres -f backend/crear-base-postgres.sql
```

Crea el rol `surco_app` y la base `surco`, y pide la clave del rol sin mostrarla.
Las tablas y el catálogo los crea Flyway al arrancar la API.

Las tablas y el catálogo los crea Flyway al arrancar el backend (`backend/src/main/resources/db/migration`).
Las claves van en variables de entorno, nunca en el código:

| Variable | Qué es |
|---|---|
| `SPRING_DATASOURCE_PASSWORD` | La clave del usuario `surco_app` |
| `APP_JWT_SECRETO` | Texto aleatorio de 32 caracteres o más para firmar las sesiones |

### 2. Backend

```bash
cd backend
./mvnw test             # unitarias (JUnit 5 + Mockito) e integración (H2 en memoria); no necesitan PostgreSQL
./mvnw spring-boot:run  # API en http://localhost:8081 (el 8080 lo ocupa VMware en el computador de desarrollo)
```

| Método y ruta | Sesión | Qué hace |
|---|---|---|
| `POST /api/auth/registro` | No | Crea la cuenta (`nombre`, `telefono`, `clave`) y devuelve `token` |
| `POST /api/auth/login` | No | Inicia sesión (`telefono`, `clave`) y devuelve `token` |
| `GET /api/catalogo` | No | Productos, categorías, mercados y unidades |
| `GET /api/precios[?productoId=]` | No | Últimos 500 precios, más recientes primero |
| `POST /api/precios` | Sí (`Authorization: Bearer token`) | Registra un precio (`productoId`, `mercadoId`, `unidadId`, `precio`, `tendencia` opcional) |
| `POST /api/productos` | Sí | Agrega un producto al catálogo (`nombre`, `categoriaId`, `unidadDefectoId`, `emoji` opcional) |

### 3. Aplicación móvil

```bash
cd app
flutter pub get
flutter test                                              # pruebas (usan un backend falso)
flutter run                                               # emulador Android o celular conectado
flutter run --dart-define=API_URL=http://IP-DEL-PC:8081   # celular real en la misma red wifi (red Privada y puerto 8081 abierto)
```

### 4. Datos de prueba (mientras llega el piloto)

```powershell
powershell -ExecutionPolicy Bypass -File datos-de-prueba.ps1
```

Crea tres cuentas de demostración y carga precios simulados de las últimas cinco semanas, para poder ver el tablero
con forma. **No son datos reales**: los nombres llevan "(demo)" y la simulación tiene semilla fija, así que la carga
es repetible. El propio script explica en sus comentarios cómo borrarlos.

### 5. Todo de una vez

```powershell
powershell -ExecutionPolicy Bypass -File levantar.ps1
```

Primero cierra lo que haya quedado corriendo de una vez anterior (los puertos 8081 y 8090 y las
ventanas de Maven o Flutter), y luego revisa PostgreSQL, arranca la API y el tablero web —cada uno en su
ventana— y abre el tablero en Edge.
Opciones: `-Navegador chrome`, `-Navegador web-server` (sin abrir navegador), `-PuertoApi`, `-PuertoWeb`.
Las claves no están en el script: se leen de las variables de entorno del usuario. Para apagar, Ctrl+C en cada ventana.

### 6. Tablero web (HU-10)

Es una **aplicación aparte** de la app móvil, con las mismas pantallas más el tablero de estadística, que es una
pestaña más y se actualiza sola cada 20 segundos. No comparten código: cada una tiene su copia y solo las une el
contrato de la API.

```bash
cd tablero
flutter run -d edge                  # desarrollo (también chrome o web-server)
flutter build web --release          # queda en build/web, listo para publicar
```

## Estructura

```
app/                           aplicación móvil Flutter (Android, iOS)
  lib/main.dart                arranque
  lib/domain/model             Producto, Categoria, Mercado, Unidad, RegistroPrecio, Tendencia, Usuario, Sesion, Catalogo, EstadisticaProducto
  lib/domain/gateways          RepositorioPrecios, RepositorioSesiones, RepositorioCatalogo (interfaces)
  lib/domain/usecase           ConsultarPrecios, RegistrarPrecio, IniciarSesion, CrearCuenta, ConsultarCatalogo, CrearProducto, ConsultarEstadisticas
  lib/data/api                 ClienteApi, PreciosApi, SesionApi, CatalogoApi (implementan los gateways)
  lib/data/mapper              JSON ↔ dominio (catálogo, precios y sesión)
  lib/estado/                  EstadoPrecios (lo que ven las pantallas) y Preferencias (ajustes y mis productos)
  lib/data/local               AlmacenPreferencias: guarda los ajustes en el celular
  lib/ui/                      tema, formatos, iconos de producto, insignia de tendencia y chips
  lib/pruebas/api_falsa.dart   backend falso que usan las pruebas
  lib/dependencias.dart        arma las capas
  lib/presentation             app.dart (armazón con pestañas), pantalla_inicio, pantalla_precios,
                               pantalla_detalle_producto, pantalla_mis_precios, pantalla_inicio_sesion,
                               pantalla_registro, pantalla_ayuda
  test/                        casos de uso, estadística, filtros, estado, arquitectura y el recorrido del productor
  android/, ios/, assets/
tablero/                       tablero web Flutter (solo consulta)
  lib/main.dart                arranque
  lib/domain, data, estado, ui, pruebas, dependencias.dart   su propia copia de las mismas capas que la app
  lib/sitio.dart               encabezado, contenido centrado y pie de página
  lib/pantalla_tablero.dart    gráficas, tabla estadística y tabla en vivo
  lib/descargas.dart, csv.dart descarga del CSV e impresión (solo en el navegador)
  test/                        las mismas pruebas de dominio, más el tablero de principio a fin
  web/, assets/
backend/                       API Spring Boot
  src/main/java/com/surco/api/
    domain/model               modelos (Usuario, CuentaAcceso, RegistroPrecio, Tendencia) y gateways (interfaces)
    domain/usecase             casos de uso: CasoUsoCrearCuenta, CasoUsoIniciarSesion, CasoUsoRegistrarPrecio, CasoUsoConsultarPrecios
    application/config         ConfiguracionCasosDeUso: registra los casos de uso como beans de Spring
    infraestructure/
      driver_adapters/jpa_repository  entidades JPA y adaptadores que implementan los gateways
      entry_points             controladores REST (auth, precios)
      encrypter, security      BCrypt y tokens JWT
      mapper, exception        conversión entidad ↔ dominio y errores en español
  src/main/resources/db/migration  esquema (Figura 1) y catálogo
docs/xp/                       artefactos de la metodología XP
```
