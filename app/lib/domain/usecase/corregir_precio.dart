import '../gateways/repositorio_precios.dart';
import '../model/catalogo.dart';
import '../model/error_app.dart';
import '../model/registro_precio.dart';
import '../model/sesion.dart';

/// HU-15: el productor corrige un precio que digitó mal.
///
/// Que el precio sea suyo lo comprueba el servidor con el token, no la app: una validación que
/// solo viva en el celular no protege nada.
class CorregirPrecio {
  const CorregirPrecio(this._precios);
  final RepositorioPrecios _precios;

  Future<RegistroPrecio> ejecutar({
    required Sesion? sesion,
    required Catalogo catalogo,
    required RegistroPrecio registro,
    required int precio,
    Tendencia? tendencia,
  }) async {
    if (sesion == null) throw const ErrorApp('Debe iniciar sesión para corregir un precio.');
    if (precio <= 0) throw const ErrorApp('El precio debe ser mayor que cero.');
    if (precio == registro.precio && tendencia == null) return registro;
    return _precios.corregir(
      catalogo: catalogo,
      sesion: sesion,
      id: registro.id,
      precio: precio,
      tendencia: tendencia,
    );
  }
}
