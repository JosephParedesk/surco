import '../model/catalogo.dart';
import '../model/producto.dart';
import '../model/registro_precio.dart';
import '../model/sesion.dart';

/// Lo que el negocio necesita para los precios. La implementación vive en la capa de datos.
abstract interface class RepositorioPrecios {
  /// Más recientes primero. El [catalogo] se usa para saber a qué producto, mercado y unidad
  /// corresponde cada id que devuelve el servidor.
  Future<List<RegistroPrecio>> ultimos(Catalogo catalogo);

  /// [claveEnvio] identifica el precio en todos sus intentos de envío: si uno llegó y la respuesta
  /// se perdió, el siguiente no lo duplica (HU-12). [vendidoEn] va solo cuando el precio esperó
  /// sin señal en el celular, para que quede con la hora en que se guardó.
  Future<RegistroPrecio> registrar({
    required Catalogo catalogo,
    required Sesion sesion,
    required Producto producto,
    required Mercado mercado,
    required Unidad unidad,
    required int precio,
    Tendencia? tendencia,
    String? claveEnvio,
    DateTime? vendidoEn,
  });

  /// Cambia el valor de un precio propio (HU-15). El servidor comprueba que sea del autor.
  Future<RegistroPrecio> corregir({
    required Catalogo catalogo,
    required Sesion sesion,
    required int id,
    required int precio,
    Tendencia? tendencia,
  });

  /// Borra un precio propio (HU-15). El servidor comprueba que sea del autor.
  Future<void> borrar({required Sesion sesion, required int id});
}
