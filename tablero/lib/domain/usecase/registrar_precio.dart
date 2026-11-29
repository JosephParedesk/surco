import '../gateways/repositorio_precios.dart';
import '../model/catalogo.dart';
import '../model/error_app.dart';
import '../model/producto.dart';
import '../model/registro_precio.dart';
import '../model/sesion.dart';

/// HU-04: un productor cuenta a qué precio vendió.
class RegistrarPrecio {
  const RegistrarPrecio(this._precios);
  final RepositorioPrecios _precios;

  /// Si [tendencia] es null, el servidor la calcula contra el último precio.
  /// [claveEnvio] y [vendidoEn] son del registro sin señal (HU-12); ver [RepositorioPrecios.registrar].
  /// Es async para que los errores lleguen siempre como Future fallido, nunca de forma síncrona.
  Future<RegistroPrecio> ejecutar({
    required Sesion? sesion,
    required Catalogo catalogo,
    required Producto producto,
    required Mercado mercado,
    required Unidad unidad,
    required int precio,
    Tendencia? tendencia,
    String? claveEnvio,
    DateTime? vendidoEn,
  }) async {
    if (sesion == null) throw const ErrorApp('Debe iniciar sesión para registrar un precio.');
    if (precio <= 0) throw const ErrorApp('El precio debe ser mayor que cero.');
    return _precios.registrar(
      catalogo: catalogo,
      sesion: sesion,
      producto: producto,
      mercado: mercado,
      unidad: unidad,
      precio: precio,
      tendencia: tendencia,
      claveEnvio: claveEnvio,
      vendidoEn: vendidoEn,
    );
  }
}
