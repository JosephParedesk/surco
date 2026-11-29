import '../gateways/repositorio_catalogo.dart';
import '../model/catalogo.dart';
import '../model/error_app.dart';
import '../model/producto.dart';
import '../model/sesion.dart';
import '../model/texto.dart';

/// HU-14: cualquier productor con cuenta agrega un producto que no esté en la lista.
class CrearProducto {
  const CrearProducto(this._catalogo);
  final RepositorioCatalogo _catalogo;

  /// Emoji propuesto mientras el productor escribe el nombre; siempre puede cambiarlo.
  static String sugerencia(String nombre, Catalogo catalogo, Categoria categoria) =>
      sugerirEmoji(nombre, catalogo.palabrasEmoji, categoria.emoji);

  /// Crea el producto. Si ya existía con otra escritura, el servidor devuelve el que ya estaba.
  Future<Producto> ejecutar({
    required Catalogo catalogo,
    required Sesion? sesion,
    required String nombre,
    required Categoria categoria,
    required Unidad unidadPorDefecto,
    required String emoji,
  }) async {
    if (sesion == null) throw const ErrorApp('Debe iniciar sesión para agregar un producto.');
    if (normalizar(nombre).replaceAll(' ', '').length < 3) {
      throw const ErrorApp('Escriba el nombre del producto, con al menos 3 letras.');
    }
    return _catalogo.crearProducto(
      catalogo: catalogo,
      sesion: sesion,
      nombre: nombre.trim(),
      categoria: categoria,
      unidadPorDefecto: unidadPorDefecto,
      emoji: emoji,
    );
  }
}
