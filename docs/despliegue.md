# Desplegar la plataforma

El servidor en Render, la base en Neon y el tablero en Vercel.

Guía para poner la API en internet. Al final el celular de cualquier productor puede consultar
precios sin que el computador del equipo esté encendido.

## Qué va dónde, y por qué

| Pieza | Dónde | Por qué ahí |
|---|---|---|
| API (Spring Boot) | Render, plan gratuito | Render no tiene entorno nativo de Java, así que va con Docker. El `Dockerfile` ya está en `backend/`. |
| Base de datos | **Neon**, plan gratuito | El PostgreSQL gratuito de Render **se borra a los 30 días**. Este proyecto tiene que seguir en pie hasta la sustentación, así que la base no puede vivir ahí. El plan gratuito de Neon no caduca. |
| Tablero web | **Vercel**, plan gratuito | Sitio estático. Vercel no trae Flutter en su imagen de compilación, así que no se compila allá: se sube `tablero/build/web` ya construido. |
| Aplicación móvil | APK que se instala a mano | No se publica en Play Store durante el piloto. |

---

## Paso 1. La base de datos en Neon

1. Crear cuenta en <https://neon.com> y un proyecto llamado `surco`.
2. Elegir la región más cercana (`AWS us-east-1` es la que menos demora desde Colombia).
3. Copiar la cadena de conexión. Neon la da en formato URI:

   ```
   postgresql://USUARIO:CLAVE@ep-algo-123456.us-east-1.aws.neon.tech/neondb?sslmode=require
   ```

4. Esa cadena **no sirve tal cual**: Spring necesita la dirección por un lado y el usuario y la
   clave por otro. Se parte en tres:

   | Variable | Valor |
   |---|---|
   | `SPRING_DATASOURCE_URL` | `jdbc:postgresql://ep-algo-123456.us-east-1.aws.neon.tech/neondb?sslmode=require` |
   | `SPRING_DATASOURCE_USERNAME` | la parte antes de los dos puntos |
   | `SPRING_DATASOURCE_PASSWORD` | la parte entre los dos puntos y la arroba |

   Ojo con el `jdbc:` del principio y con dejar el `?sslmode=require`: Neon rechaza las
   conexiones sin cifrar.

No hay que crear ninguna tabla a mano. Flyway corre las migraciones `V1` a `V7` la primera vez
que el servidor arranca y deja el esquema y el catálogo inicial listos.

---

## Paso 2. El servicio en Render

Con el archivo `render.yaml` que ya está en la raíz del repositorio:

1. En Render: **New → Blueprint**, y escoger el repositorio.
2. Render lee `render.yaml` y propone el servicio `surco-api`.
3. Pide los valores de las variables marcadas como secretas. Ver el paso 3.

Si el Blueprint da problemas, sale igual creándolo a mano: **New → Web Service**, escoger el
repositorio, *Language*: **Docker**, *Root Directory*: `backend`, *Health Check Path*:
`/api/salud`, plan **Free**.

> El primer despliegue tarda varios minutos: tiene que bajar las dependencias de Maven y
> compilar. Los siguientes son más rápidos porque Docker reaprovecha esa capa.

---

## Paso 3. Las variables de entorno

Se escriben en Render, en *Environment*. **Ninguna de estas va al repositorio.**

| Variable | Qué poner |
|---|---|
| `SPRING_DATASOURCE_URL` | La del paso 1. |
| `SPRING_DATASOURCE_USERNAME` | La del paso 1. |
| `SPRING_DATASOURCE_PASSWORD` | La del paso 1. |
| `APP_JWT_SECRETO` | Una clave al azar, **mínimo 32 caracteres**. Ver abajo cómo generarla. |
| `APP_CORS_ORIGENES` | La dirección del tablero, por ejemplo `https://tablero.surco.co`. Varias se separan con coma, **sin barra al final**. |
| `APP_KEEPALIVE_URL` | `https://surco-api.onrender.com/api/salud`, con el nombre real del servicio. |
| `FCM_CREDENCIALES` | `/etc/secrets/firebase.json` (ver paso 4), o vacío para dejar los avisos apagados. |

Para generar la clave de los tokens, en PowerShell:

```bash
[Convert]::ToBase64String((1..48 | ForEach-Object { Get-Random -Maximum 256 }))
```

Si esa clave cambia, **todas las sesiones abiertas dejan de servir** y los productores tienen que
volver a iniciar sesión. No es grave, pero conviene no cambiarla sin motivo.

---

## Paso 4. Las credenciales de Firebase

El archivo de la cuenta de servicio es un secreto y no está en el repositorio. En Render:

1. *Environment → Secret Files → Add Secret File*.
2. Nombre: `firebase.json`. Contenido: el del archivo
   `C:\TrabajoDeGrado\credenciales-firebase.json`.
3. Render lo deja en `/etc/secrets/firebase.json`, que es lo que apunta `FCM_CREDENCIALES`.

Sin esto el servidor arranca igual; simplemente no manda avisos a la barra de notificaciones.

---

## Paso 5. La cuenta administradora

El panel de monitoreo solo lo ven las cuentas marcadas en la base. Después del primer despliegue,
crear la cuenta desde la aplicación y luego, en la consola SQL de Neon:

```sql
UPDATE usuario SET es_admin = TRUE WHERE telefono = '3125196700';
```

Quitarlo es el mismo `UPDATE` con `FALSE`, y surte efecto de inmediato: el permiso se consulta en
cada petición y no viaja dentro del token.

---

## Paso 6. Apuntar los clientes al servidor

**Aplicación móvil** — se compila con la dirección adentro:

```bash
cd app && flutter build apk --release --dart-define=API_URL=https://surco-api.onrender.com
```

Las instalaciones que ya estén en los celulares se pueden reapuntar sin reinstalar: con la cuenta
de soporte, en *Ayuda → Dirección del servidor*.

**Tablero web** — igual, al compilar:

```bash
cd tablero && flutter build web --dart-define=API_URL=https://surco-api.onrender.com
```

Y la dirección donde quede publicado el tablero tiene que estar en `APP_CORS_ORIGENES`, o el
navegador bloquea las consultas aunque la API responda bien.

---

## Paso 7. El tablero en Vercel

El tablero es una página estática: un montón de archivos que el navegador descarga. No hay nada
que ejecutar del lado del servidor.

**No se compila en Vercel.** Su imagen de compilación no trae Flutter, y hacer que lo instale en
cada despliegue agrega varios minutos y una cosa más que se puede romper. Se compila aquí y se
sube la carpeta ya construida.

### Compilar

```bash
cd tablero && flutter build web --dart-define=API_URL=https://surco-api.onrender.com
```

Dos cosas que importan:

- **La dirección del servidor queda dentro del archivo compilado.** Si cambia, hay que volver a
  compilar y volver a publicar; no se puede cambiar desde la página como sí se puede en el
  celular.
- **Borre `build/web` antes de compilar para producción.** `flutter build web` no limpia la
  carpeta: lo que haya quedado de pruebas anteriores sigue ahí y se publicaría. Ya pasó una vez
  con un `hoja.html` suelto.

  ```bash
  cd tablero && rm -rf build/web && flutter build web --dart-define=API_URL=...
  ```

  Borrar `build/web` también borra `build/web/.vercel`, que es lo que une la carpeta con el
  proyecto de Vercel. Guárdela antes y vuelva a ponerla después de compilar; si no, `vercel --prod`
  pregunta otra vez por el proyecto.

### Publicar

La primera vez, desde la carpeta construida:

```bash
cd tablero/build/web && npx vercel login && npx vercel --prod
```

Vercel pregunta por el proyecto; se responde que es nuevo, se le pone `surco` y
se deja el directorio en `./`. No hay comando de compilación: los archivos ya están listos.

De ahí en adelante, cada publicación son dos líneas. En PowerShell 5.1, que no acepta `&&`, se
separan con `;`:

```bash
cd tablero/build/web && npx vercel --prod --yes
npx vercel alias set <dirección que imprimió el comando anterior> surco.vercel.app
```

**La segunda línea no es opcional.** `surco.vercel.app` está asignada a mano a una
publicación, así que `vercel --prod` no la mueve: la versión nueva queda en una dirección propia
(`surco-xxxxxxxxx-tu-equipo.vercel.app`) y en `surco-tu-equipo.vercel.app`, las
dos tras el inicio de sesión de Vercel (Deployment Protection), mientras la dirección pública sigue
mostrando la anterior. `vercel alias set` la pasa a la nueva. Para comprobarlo, la página publicada
debe traer algún texto nuevo:

```bash
curl -s https://surco.vercel.app/main.dart.js | grep -c "texto nuevo"
```

El proyecto de Vercel (de tu equipo) también está conectado al repositorio y crea una
publicación con cada push a `main`. Esas no sirven, porque publican el código fuente y no
`build/web`, pero tampoco hacen daño mientras la dirección pública siga asignada a mano.

### El `vercel.json`

Está en `tablero/web/vercel.json`, no en `build/web`. Flutter copia todo lo que hay en `web/`
hacia `build/web` al compilar, así que cada compilación deja la carpeta lista para publicar sin
tener que acordarse de copiar nada.

Hace dos cosas:

- Manda cualquier dirección que no corresponda a un archivo hacia `index.html`, que es lo que
  necesita una página de una sola pantalla para no devolver un 404 si alguien escribe mal la
  dirección.
- Prohíbe guardar en caché `index.html`, `flutter_service_worker.js` y `version.json`. Sin esto
  un navegador que ya visitó el tablero puede seguir mostrando la versión vieja después de
  publicar una corrección, y es de las fallas más difíciles de entender cuando pasa.

### Después de publicar

Vercel da la dirección del tablero: hoy es `https://surco.vercel.app`. **Hay que agregarla a
`APP_CORS_ORIGENES` en Render**, sin barra al final y separando con coma si hay varias. Si no, la
API responde bien pero el navegador bloquea las consultas y el tablero se queda vacío sin decir
por qué.

> Vercel también tiene conector para Claude, pero es de solo lectura: sirve para mirar proyectos y
> despliegues, no para publicar. Por eso la publicación va con la línea de comandos.

---

## Comprobar que quedó bien

```bash
curl https://surco-api.onrender.com/api/salud
```

Debe responder `{"estado":"ok","momento":"..."}`. Si tarda cerca de un minuto la primera vez, es
el arranque en frío, no una falla.

Después:

```bash
curl https://surco-api.onrender.com/api/catalogo
```

Si devuelve los productos, Flyway corrió bien y la base quedó conectada.

Y abrir el tablero publicado: si muestra precios, la dirección del servidor y el CORS quedaron
bien. Si se queda cargando, casi siempre es que falta la dirección de Vercel en
`APP_CORS_ORIGENES`.

---

## Lo que hay que saber del plan gratuito

Esto no son detalles menores: determinan cómo se comporta la plataforma el día de la
sustentación.

**El servicio se duerme.** Render apaga un servicio gratuito tras 15 minutos sin recibir
peticiones, y volver a encenderlo tarda cerca de un minuto. Por eso el servidor se manda un
latido a sí mismo cada 10 minutos (`MantenerDespierto`).

**El latido sostiene, no resucita.** Una vez dormido el servicio, el programador de tareas también
está dormido y nadie manda el latido. Lo despierta la primera persona que entre, y esa persona
paga la espera. Antes de una demostración, abrir la aplicación unos minutos antes.

**Por eso el latido solo va de 6 a 22.** Render da 750 horas de servicio al mes y un mes tiene
unas 730: mantenerlo despierto las veinticuatro horas se gasta prácticamente toda la cuota y no
deja margen para nada más. La franja se cambia con `APP_KEEPALIVE_DESDE_HORA` y
`APP_KEEPALIVE_HASTA_HORA`.

**La cuota de Neon es de cómputo, no de tiempo.** El plan gratuito da 100 horas de cómputo al mes
y la base se suspende sola cuando nadie la usa. Dos decisiones del código existen justamente por
esto: `/api/salud` no consulta la base —si lo hiciera, el latido mantendría despierta también la
base— y el pool de conexiones está configurado para soltar las conexiones ociosas
(`spring.datasource.hikari.minimum-idle=0`). Si se cambia cualquiera de las dos cosas, la cuota de
Neon se agota a mitad de mes.

**El disco no guarda nada.** Un servicio gratuito pierde los archivos que escriba cada vez que se
reinicia. No afecta a este proyecto, que todo lo guarda en la base, pero hay que tenerlo presente
si algún día se suben fotos.
