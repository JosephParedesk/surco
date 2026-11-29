import '../model/catalogo.dart';
import '../model/producto.dart';
import '../model/sesion.dart';

/// Lo que la app necesita del catálogo compartido (HU-14).
abstract interface class RepositorioCatalogo {
  Future<Catalogo> consultar();

  /// Agrega un producto. Si ya existe uno con el mismo nombre, el servidor devuelve el existente.
  Future<Producto> crearProducto({
    required Catalogo catalogo,
    required Sesion sesion,
    required String nombre,
    required Categoria categoria,
    required Unidad unidadPorDefecto,
    required String emoji,
  });
}
