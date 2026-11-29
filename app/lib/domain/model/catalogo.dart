import 'producto.dart';
import 'texto.dart';

/// Productos, categorías, mercados y unidades que la app trae del servidor (HU-14).
class Catalogo {
  const Catalogo({
    required this.categorias,
    required this.unidades,
    required this.mercados,
    required this.productos,
    required this.palabrasEmoji,
  });

  final List<Categoria> categorias;
  final List<Unidad> unidades;
  final List<Mercado> mercados;
  final List<Producto> productos;

  /// Palabras conocidas y su emoji, para sugerir igual que el servidor.
  final Map<String, String> palabrasEmoji;

  static const vacio = Catalogo(categorias: [], unidades: [], mercados: [], productos: [], palabrasEmoji: {});

  bool get estaVacio => productos.isEmpty;

  Producto? productoPorId(Object? id) => productos.where((p) => p.id == id).firstOrNull;

  Mercado? mercadoPorId(Object? id) => mercados.where((m) => m.id == id).firstOrNull;

  Unidad? unidadPorId(Object? id) => unidades.where((u) => u.id == id).firstOrNull;

  /// Busca tolerando tildes, mayúsculas y plurales: "papas" encuentra "Papa".
  List<Producto> buscar(String consulta, {Categoria? categoria}) {
    final buscado = normalizar(consulta);
    return productos
        .where((p) => categoria == null || p.categoria.id == categoria.id)
        .where((p) => buscado.isEmpty || normalizar(p.nombre).contains(buscado))
        .toList();
  }

  /// true si ya hay un producto con ese nombre, aunque esté escrito distinto.
  bool existe(String nombre) {
    final buscado = normalizar(nombre);
    return productos.any((p) => normalizar(p.nombre) == buscado);
  }

  Catalogo con(Producto producto) =>
      Catalogo(categorias: categorias, unidades: unidades, mercados: mercados,
          productos: [...productos, producto], palabrasEmoji: palabrasEmoji);
}
