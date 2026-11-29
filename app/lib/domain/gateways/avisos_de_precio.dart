/// Avisos en la barra de notificaciones cuando alguien reporta un precio de un producto seguido
/// (HU-13).
///
/// Funciona por *temas*: el celular le dice a Google "sigo el producto 7" y el servidor publica
/// "a quien siga el producto 7". El servidor nunca guarda quién sigue qué, así que esto no
/// necesita cuenta ni manda a ninguna parte los favoritos, que se quedan en el celular.
///
/// Es un gateway: el estado declara qué necesita y la capa de datos decide con qué se hace. En
/// las pruebas se cambia por una versión en memoria y no se habla con Google.
abstract class AvisosDePrecio {
  /// El nombre del tema de un producto.
  ///
  /// El servidor arma exactamente este mismo texto (ver `AvisoDePrecio.temaDe` en el backend):
  /// si cambia de un lado, hay que cambiarlo del otro o los avisos no llegan.
  static String temaDe(int productoId) => 'producto-$productoId';

  /// Pide el permiso de notificaciones, obligatorio desde Android 13.
  ///
  /// Devuelve true si el productor lo concedió
  Future<bool> pedirPermiso();

  Future<void> seguir(int productoId);

  Future<void> dejarDeSeguir(int productoId);
}
