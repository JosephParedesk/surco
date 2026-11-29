class Categoria {
  const Categoria({required this.id, required this.nombre, required this.emoji});
  final int id;
  final String nombre;
  final String emoji;
}

class Unidad {
  const Unidad({required this.id, required this.singular, required this.plural, required this.emoji});
  final int id;
  final String singular;
  final String plural;
  final String emoji;
}

class Mercado {
  const Mercado({required this.id, required this.nombre});
  final int id;
  final String nombre;
}

class Producto {
  const Producto({
    required this.id,
    required this.nombre,
    required this.emoji,
    required this.categoria,
    required this.unidadPorDefecto,
  });
  final int id;
  final String nombre;
  final String emoji;
  final Categoria categoria;
  final Unidad unidadPorDefecto;
}
