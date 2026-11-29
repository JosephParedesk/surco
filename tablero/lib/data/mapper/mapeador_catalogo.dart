import '../../domain/model/catalogo.dart';
import '../../domain/model/producto.dart';

/// Convierte el JSON del catálogo en modelos del dominio.
class MapeadorCatalogo {
  const MapeadorCatalogo._();

  static Catalogo desdeJson(Object? item) {
    final json = item as Map<String, dynamic>;
    final categorias = (json['categorias'] as List<dynamic>).map(_categoria).toList();
    final unidades = (json['unidades'] as List<dynamic>).map(_unidad).toList();
    final mercados = (json['mercados'] as List<dynamic>).map(_mercado).toList();
    return Catalogo(
      categorias: categorias,
      unidades: unidades,
      mercados: mercados,
      productos: (json['productos'] as List<dynamic>)
          .map((p) => producto(p, categorias, unidades))
          .nonNulls
          .toList(),
      palabrasEmoji: Map<String, String>.from(json['palabrasEmoji'] as Map),
    );
  }

  static Categoria _categoria(Object? item) {
    final json = item as Map<String, dynamic>;
    return Categoria(id: json['id'] as int, nombre: json['nombre'] as String, emoji: json['emoji'] as String);
  }

  static Unidad _unidad(Object? item) {
    final json = item as Map<String, dynamic>;
    return Unidad(
      id: json['id'] as int,
      singular: json['singular'] as String,
      plural: json['plural'] as String,
      emoji: _emojisUnidad[json['id']] ?? '📦',
    );
  }

  static Mercado _mercado(Object? item) {
    final json = item as Map<String, dynamic>;
    return Mercado(id: json['id'] as int, nombre: json['nombre'] as String);
  }

  /// null si el producto apunta a una categoría o unidad que no vino en el catálogo.
  static Producto? producto(Object? item, List<Categoria> categorias, List<Unidad> unidades) {
    final json = item as Map<String, dynamic>;
    final categoria = categorias.where((c) => c.id == json['categoriaId']).firstOrNull;
    final unidad = unidades.where((u) => u.id == json['unidadDefectoId']).firstOrNull;
    if (categoria == null || unidad == null) return null;
    return Producto(
      id: json['id'] as int,
      nombre: json['nombre'] as String,
      emoji: json['emoji'] as String,
      categoria: categoria,
      unidadPorDefecto: unidad,
    );
  }

  /// Los emojis de las unidades son de presentación y no viajan por la API.
  static const _emojisUnidad = {1: '⚖️', 2: '🥩', 3: '🧺', 4: '🛍️', 5: '📦'};
}
