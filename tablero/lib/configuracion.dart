/// Celular de la cuenta que puede cambiar la dirección del servidor desde la propia aplicación.
///
/// Es una **puerta de mantenimiento** para el piloto: mientras el servidor no tenga una dirección
/// fija, el equipo necesita poder apuntar la app a otra sin volver a instalarla. No es una medida
/// de seguridad: quien tenga el APK puede abrirlo y ver este número. Lo único que impide es que un
/// productor cambie la dirección sin querer.
///
/// Se puede cambiar al compilar:
///
///     flutter build apk --dart-define=TELEFONO_SOPORTE=3001234567
const telefonoDeSoporte = String.fromEnvironment('TELEFONO_SOPORTE', defaultValue: '3125196700');

/// Celulares del equipo a los que el productor puede escribir por WhatsApp desde la ayuda.
///
/// Son dos para repartir las consultas entre las dos personas del proyecto: la ayuda escoge uno
/// al azar cada vez que se abre, en vez de mandárselas todas siempre al mismo.
const whatsappDeSoporte = ['3125196700', '3137778653'];

/// Indicativo del país, que es lo que wa.me necesita delante del número.
const indicativoPais = '57';
