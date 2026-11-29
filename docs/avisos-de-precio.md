# Avisos de precio en la barra de notificaciones (HU-13)

Cuando alguien reporta un precio de un producto que un productor sigue, al productor le llega una
notificación al celular aunque tenga la aplicación cerrada.

## Por qué hace falta Firebase

Un servidor no puede abrirle una conexión a un celular: con datos móviles no tiene dirección fija,
está detrás del NAT del operador y se duerme. El que tiene que conectarse es el teléfono.

Una aplicación tampoco puede dejar su propia conexión abierta contra la API: Android la corta a los
pocos minutos de bloquear la pantalla para ahorrar batería, y MIUI más rápido todavía. El sistema
operativo hace **una sola excepción**: mantiene él mismo una conexión permanente con Google y
despierta a la aplicación cuando llega un mensaje por ahí. Ese privilegio es de Firebase Cloud
Messaging y una aplicación no lo puede imitar.

Por eso la clase que decide a quién avisar sí es nuestra (`AvisadorFcm`), pero la que entrega es
Google.

**Costo**: enviar mensajes por FCM no tiene costo ni cupo; está en el plan sin costo de Firebase,
que no pide tarjeta. El costo real es la dependencia de un servicio de Google en un proyecto cuyo
argumento es la autonomía de la comunidad sobre su información; no hay alternativa práctica en
Android, pero conviene que quede dicho.

## Por qué por temas y no por dispositivo

Firebase deja mandar un mensaje a un *tema*: una etiqueta a la que los celulares se suscriben
solos. La aplicación le dice a Google «este celular sigue `producto-7`» y el servidor publica «a
quien siga el producto 7».

Esto cambia tres cosas frente a guardar los dispositivos en la base de datos:

- **No hace falta cuenta.** Cualquiera que instale la aplicación recibe avisos de lo que siga.
- **Los favoritos no salen del celular.** El servidor nunca sabe quién sigue qué, así que no hay un
  dato personal más que recoger ni que autorizar (HU-09, Ley 1581 de 2012).
- **No hay tabla nueva, ni endpoint, ni migración.** Un `POST` por precio registrado.

Lo que se pierde: el mensaje es igual para todos los que sigan ese producto, no se puede
personalizar por persona. Para «Nuevo precio de papa — $95.000 por bulto en la Plaza» da igual.

El nombre del tema lo arman los dos lados por separado y tiene que coincidir:

| Dónde | Qué |
| --- | --- |
| Servidor | `AvisoDePrecio.temaDe(idProducto)` |
| Aplicación | `AvisosDePrecio.temaDe(productoId)` |

## Qué se tocó

**Servidor**
- `domain/model/precio/gateways/AvisadorDePrecios.java` — el gateway; el dominio solo declara que
  el aviso tiene que salir.
- `CasoUsoRegistrarPrecio` — llama al gateway después de guardar.
- `infraestructure/driver_adapters/avisos/AvisoDePrecio.java` — redacta el texto (probado sin
  Firebase ni internet).
- `infraestructure/driver_adapters/avisos/AvisadorFcm.java` — lo entrega a Google, sin esperar la
  respuesta.

**Aplicación**
- `domain/gateways/avisos_de_precio.dart` — el gateway.
- `data/local/avisos_firebase.dart` — suscribe y desuscribe con `firebase_messaging`.
- `estado/preferencias.dart` — al marcar un favorito suscribe, al quitarlo desuscribe, y al
  arrancar vuelve a suscribir todo (`sincronizarAvisos`).

Si Firebase no está configurado, las dos partes se quedan calladas y todo lo demás funciona igual:
los avisos siguen viéndose dentro de la aplicación, como antes.

## Puesta en marcha

### 1. Crear el proyecto (una sola vez, en el navegador)

1. Entrar a <https://console.firebase.google.com> con la cuenta de Google del equipo.
2. **Crear un proyecto** llamado `Surco`. Google Analytics se puede desactivar: no se usa.
   No pide tarjeta.
3. Dentro del proyecto, **agregar una aplicación de Android** con el nombre de paquete exacto:
   `com.surco.app`
4. Descargar el **`google-services.json`** que ofrece y guardarlo en
   `app/android/app/google-services.json`.
5. En **Configuración del proyecto → Cuentas de servicio → Generar nueva clave privada**, descargar
   el JSON de la cuenta de servicio y guardarlo **fuera del repositorio**, por ejemplo en
   `C:\TrabajoDeGrado\credenciales-firebase.json`.

Los dos archivos son secretos y están en los `.gitignore`.

### 2. Encender el servidor

```bash
set FCM_CREDENCIALES=C:\TrabajoDeGrado\credenciales-firebase.json
```

Al arrancar, la API escribe en el registro `Avisos de precio encendidos.` Si falta la variable
escribe `Avisos de precio apagados` y sigue funcionando normal.

### 3. Enchufar la aplicación (ya hecho)

El complemento de Google que lee el `google-services.json` ya está puesto, en la variante de
Kotlin, que es la que usa el proyecto:

- `app/android/settings.gradle.kts`, en el bloque `plugins`:
  `id("com.google.gms.google-services") version "4.5.0" apply false`
- `app/android/app/build.gradle.kts`, en el bloque `plugins`:
  `id("com.google.gms.google-services")`

En los proyectos Flutter nuevos la versión va en `settings.gradle.kts`, no en el
`build.gradle.kts` de la raíz como dice la consola de Firebase.

**Ojo**: desde que está este complemento, compilar la aplicación **exige** el
`app/android/app/google-services.json`. Quien clone el repositorio tiene que bajarlo de la consola
antes de compilar, porque el archivo no se sube (ver `.gitignore`).

## Lo que queda por resolver

- **Quien reporta el precio también recibe el aviso de su propio reporte.** Con un mensaje de tipo
  notificación, Android lo muestra antes de que la aplicación pueda opinar. El mensaje ya lleva
  `idAutor` para poder filtrarlo; para aprovecharlo habría que mandar mensajes de solo datos y
  dibujar la notificación desde la aplicación con `flutter_local_notifications`.
- **Tocar el aviso abre la aplicación, no el producto.** Falta leer `idProducto` del mensaje y
  navegar al detalle.
- **El servidor solo avisa si está prendido.** Hoy corre en el portátil; para el piloto da igual
  —el precio entra por ese mismo servidor—, pero depende del alojamiento que todavía está pendiente.
- **Una corrección de precio no avisa**, solo un precio nuevo.
