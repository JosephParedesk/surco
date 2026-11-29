/// Lo que la aplicación necesita del almacenamiento del propio celular: los ajustes de
/// presentación y los productos que el productor sigue.
///
/// Es un gateway, como los repositorios: el dominio y el estado declaran qué necesitan y la capa de
/// datos decide con qué se guarda. Así no hay un plugin del celular metido en la lógica, y en las
/// pruebas se cambia por una versión en memoria.
abstract class AlmacenLocal {
  /// El valor guardado con esa clave, o null si nunca se guardó.
  String? leer(String clave);

  Future<void> guardar(String clave, String valor);
}
