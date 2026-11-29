import 'producto.dart';
import 'rango_fechas.dart';
import 'registro_precio.dart';
import 'texto.dart';

/// Lo que el usuario está mirando en el tablero: por qué recortó los datos (HU-10).
///
/// Juntar los filtros en un solo objeto evita tener que pasar seis parámetros sueltos a cada
/// gráfica y, sobre todo, garantiza que todos los paneles miren exactamente los mismos datos.
class Filtros {
  const Filtros({
    this.rango = RangoFechas.todo,
    this.categoria,
    this.mercado,
    this.unidad,
    this.texto = '',
    this.soloRecientes = false,
  });

  /// Periodo que se está mirando.
  final RangoFechas rango;

  /// Solo una categoría de productos.
  final Categoria? categoria;

  /// Solo lo que se reportó en un mercado.
  final Mercado? mercado;

  /// Solo lo que se vende en una unidad (bulto, canastilla...).
  final Unidad? unidad;

  /// Búsqueda por nombre del producto; tolera tildes, mayúsculas y plurales.
  final String texto;

  /// Deja fuera lo que nadie reporta hace más de una semana: sirve para decidir con datos vivos.
  final bool soloRecientes;

  Filtros copiarCon({
    RangoFechas? rango,
    Categoria? categoria,
    Mercado? mercado,
    Unidad? unidad,
    String? texto,
    bool? soloRecientes,
    bool limpiarCategoria = false,
    bool limpiarMercado = false,
    bool limpiarUnidad = false,
  }) =>
      Filtros(
        rango: rango ?? this.rango,
        categoria: limpiarCategoria ? null : (categoria ?? this.categoria),
        mercado: limpiarMercado ? null : (mercado ?? this.mercado),
        unidad: limpiarUnidad ? null : (unidad ?? this.unidad),
        texto: texto ?? this.texto,
        soloRecientes: soloRecientes ?? this.soloRecientes,
      );

  /// true si no hay nada recortado, salvo el periodo.
  bool get sinRecortes =>
      categoria == null && mercado == null && unidad == null && texto.trim().isEmpty && !soloRecientes;

  /// Deja solo los precios que el usuario quiere ver.
  ///
  /// [registros]: todos los precios conocidos
  /// [ahora]: momento actual, para saber qué es "reciente"
  List<RegistroPrecio> aplicar(List<RegistroPrecio> registros, {required DateTime ahora}) {
    final buscado = normalizar(texto);
    return registros.where((r) {
      if (!rango.contiene(r.fecha)) return false;
      if (categoria != null && r.producto.categoria.id != categoria!.id) return false;
      if (mercado != null && r.mercado.id != mercado!.id) return false;
      if (unidad != null && r.unidad.id != unidad!.id) return false;
      if (buscado.isNotEmpty && !normalizar(r.producto.nombre).contains(buscado)) return false;
      if (soloRecientes && ahora.difference(r.fecha).inDays >= 7) return false;
      return true;
    }).toList();
  }
}

/// Cómo se ordena la tabla de precios.
enum OrdenTabla {
  precio('Precio'),
  nombre('Producto'),
  reportes('Reportes'),
  variacion('Variación'),
  reciente('Más reciente');

  const OrdenTabla(this.etiqueta);
  final String etiqueta;
}
