import '../gateways/repositorio_precios.dart';
import '../model/error_app.dart';
import '../model/registro_precio.dart';
import '../model/sesion.dart';

/// HU-15: el productor borra un precio que reportó por error, por ejemplo uno repetido.
class BorrarPrecio {
  const BorrarPrecio(this._precios);
  final RepositorioPrecios _precios;

  Future<void> ejecutar({required Sesion? sesion, required RegistroPrecio registro}) async {
    if (sesion == null) throw const ErrorApp('Debe iniciar sesión para borrar un precio.');
    return _precios.borrar(sesion: sesion, id: registro.id);
  }
}
