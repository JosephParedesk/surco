import '../model/estadistica_producto.dart';
import '../model/filtros.dart';
import '../model/producto.dart';
import '../model/rango_fechas.dart';
import '../model/registro_precio.dart';

/// HU-10: resúmenes estadísticos para el tablero web.
///
/// Se agrupa por **producto y unidad**: comparar el precio de un bulto con el de un kilo no diría
/// nada. Cada fila del tablero es entonces "Papa por bulto", "Café por arroba", etc.
class ConsultarEstadisticas {
  const ConsultarEstadisticas._();

  /// Un resumen por producto y unidad, del precio típico más alto al más bajo.
  ///
  /// [registros]: precios reportados por la comunidad
  /// [categoria]: si se indica, solo los productos de esa categoría
  static List<EstadisticaProducto> porProducto(List<RegistroPrecio> registros,
      {Categoria? categoria, RangoFechas? rango, DateTime? hasta}) {
    final visibles = (rango ?? RangoFechas.todo).filtrar(registros, (r) => r.fecha);
    final grupos = <String, List<RegistroPrecio>>{};
    for (final registro in visibles) {
      if (categoria != null && registro.producto.categoria.id != categoria.id) continue;
      grupos.putIfAbsent('${registro.producto.id}-${registro.unidad.id}', () => []).add(registro);
    }
    return grupos.values.map((grupo) => _resumir(grupo, hasta)).toList()
      ..sort((a, b) => b.precioTipico.compareTo(a.precioTipico));
  }

  /// El producto más caro (por precio típico) de la categoría, o de todas si no se indica.
  static EstadisticaProducto? masCaro(List<RegistroPrecio> registros, {Categoria? categoria, RangoFechas? rango}) =>
      porProducto(registros, categoria: categoria, rango: rango).firstOrNull;

  /// El producto más barato (por precio típico).
  static EstadisticaProducto? masBarato(List<RegistroPrecio> registros, {Categoria? categoria, RangoFechas? rango}) =>
      porProducto(registros, categoria: categoria, rango: rango).lastOrNull;

  /// El producto cuyo precio más varía entre mercados y días: donde más se gana comparando.
  static EstadisticaProducto? masVariable(List<RegistroPrecio> registros,
      {Categoria? categoria, RangoFechas? rango}) {
    final todas = porProducto(registros, categoria: categoria, rango: rango);
    if (todas.isEmpty) return null;
    return todas.reduce((a, b) => b.diferencia > a.diferencia ? b : a);
  }

  /// Precio típico (la mediana) por mercado de un producto: para comparar dónde se paga mejor.
  static Map<Mercado, int> precioTipicoPorMercado(List<RegistroPrecio> registros, Producto producto, Unidad unidad,
      {RangoFechas? rango}) {
    final grupos = <Mercado, List<int>>{};
    for (final registro in (rango ?? RangoFechas.todo).filtrar(registros, (r) => r.fecha)) {
      if (registro.producto.id != producto.id || registro.unidad.id != unidad.id) continue;
      grupos.putIfAbsent(registro.mercado, () => []).add(registro.precio);
    }
    return grupos.map((mercado, precios) => MapEntry(mercado, mediana(precios)));
  }

  /// Mapa de calor: para cada producto y unidad, su precio típico en cada mercado.
  ///
  /// Es la tabla que responde de un vistazo "¿dónde está más barato cada cosa?".
  static Map<EstadisticaProducto, Map<Mercado, int>> porProductoYMercado(List<RegistroPrecio> registros,
      {Categoria? categoria, RangoFechas? rango, DateTime? hasta}) {
    final filas = porProducto(registros, categoria: categoria, rango: rango, hasta: hasta);
    return {
      for (final fila in filas)
        fila: precioTipicoPorMercado(registros, fila.producto, fila.unidad, rango: rango),
    };
  }

  /// Cuántos precios se han reportado en cada categoría: sirve para ver de qué habla la comunidad.
  ///
  /// Se cuentan reportes y no promedios de precio porque mezclar bultos, kilos y canastillas de
  /// categorías distintas daría un número que no significa nada.
  static Map<Categoria, int> reportesPorCategoria(List<RegistroPrecio> registros, {RangoFechas? rango}) {
    final conteo = <Categoria, int>{};
    for (final registro in (rango ?? RangoFechas.todo).filtrar(registros, (r) => r.fecha)) {
      conteo.update(registro.producto.categoria, (n) => n + 1, ifAbsent: () => 1);
    }
    return conteo;
  }

  /// Cuántos precios se reportaron cada día, incluidos los días en cero, del más antiguo al más nuevo.
  ///
  /// [hasta]: último día del periodo (normalmente hoy)
  /// [dias]: cuántos días hacia atrás se muestran
  static List<({DateTime dia, int reportes})> reportesPorDia(
    List<RegistroPrecio> registros, {
    required DateTime hasta,
    int dias = 14,
    Categoria? categoria,
  }) {
    final ultimo = DateTime(hasta.year, hasta.month, hasta.day);
    final conteo = <DateTime, int>{};
    for (final registro in registros) {
      if (categoria != null && registro.producto.categoria.id != categoria.id) continue;
      final dia = DateTime(registro.fecha.year, registro.fecha.month, registro.fecha.day);
      conteo.update(dia, (n) => n + 1, ifAbsent: () => 1);
    }
    return [
      for (var i = dias - 1; i >= 0; i--)
        (dia: ultimo.subtract(Duration(days: i)), reportes: conteo[ultimo.subtract(Duration(days: i))] ?? 0),
    ];
  }

  /// Precio promedio por día de un producto y unidad, del día más antiguo al más reciente.
  static List<({DateTime dia, int promedio})> serieDiaria(
      List<RegistroPrecio> registros, Producto producto, Unidad unidad) {
    final porDia = <DateTime, List<int>>{};
    for (final registro in registros) {
      if (registro.producto.id != producto.id || registro.unidad.id != unidad.id) continue;
      final dia = DateTime(registro.fecha.year, registro.fecha.month, registro.fecha.day);
      porDia.putIfAbsent(dia, () => []).add(registro.precio);
    }
    final dias = porDia.keys.toList()..sort();
    return [
      for (final dia in dias)
        (dia: dia, promedio: (porDia[dia]!.reduce((a, b) => a + b) / porDia[dia]!.length).round()),
    ];
  }

  /// Mediana de una lista de precios: el valor del medio, o el promedio de los dos del medio.
  static int mediana(List<int> precios) {
    final ordenados = [...precios]..sort();
    final medio = ordenados.length ~/ 2;
    return ordenados.length.isOdd
        ? ordenados[medio]
        : ((ordenados[medio - 1] + ordenados[medio]) / 2).round();
  }

  /// Precios que se salen de lo razonable: por debajo de Q1 − 1,5·RIC o por encima de Q3 + 1,5·RIC.
  ///
  /// Es la regla de caja y bigotes de Tukey. Con menos de seis reportes no se aplica: con tan pocos
  /// datos el propio dato raro desplaza los cuartiles y la regla deja de detectarlo.
  static List<RegistroPrecio> atipicos(List<RegistroPrecio> registros) {
    if (registros.length < 6) return const [];
    final ordenados = [...registros]..sort((a, b) => a.precio.compareTo(b.precio));
    final precios = ordenados.map((r) => r.precio).toList();
    final q1 = mediana(precios.sublist(0, precios.length ~/ 2));
    final q2 = mediana(precios.sublist((precios.length + 1) ~/ 2));
    final ric = q2 - q1;
    final minimo = q1 - 1.5 * ric;
    final maximo = q2 + 1.5 * ric;
    return ordenados.where((r) => r.precio < minimo || r.precio > maximo).toList();
  }

  /// Cuánto pueden separarse en el tiempo dos reportes para que uno respalde al otro (HU-11).
  static const ventanaConfirmacion = Duration(hours: 48);

  /// Cuánto puede alejarse el precio de otra persona para contar como parecido: un 10 %.
  static const toleranciaConfirmacion = 0.10;

  /// Ids de los precios «confirmados»: otra persona reportó el mismo producto, en el mismo mercado y
  /// la misma unidad, con menos de 48 horas de diferencia y un precio que no se aleja más del 10 %.
  ///
  /// Un mismo productor no se confirma a sí mismo: tres reportes suyos no valen lo que dos vecinos.
  // ponytail: compara todos contra todos; con el tope de 500 precios del servidor sobra.
  static Set<int> confirmados(List<RegistroPrecio> registros) => {
        for (final r in registros)
          if (registros.any((otro) => otro.id != r.id && _respalda(otro, r))) r.id,
      };

  static bool _respalda(RegistroPrecio otro, RegistroPrecio r) =>
      otro.producto.id == r.producto.id &&
      otro.mercado.id == r.mercado.id &&
      otro.unidad.id == r.unidad.id &&
      // Por nombre, que es lo que ve quien consulta: dos homónimos no se confirman entre sí.
      otro.reportadoPor != r.reportadoPor &&
      otro.fecha.difference(r.fecha).abs() <= ventanaConfirmacion &&
      (otro.precio - r.precio).abs() <= r.precio * toleranciaConfirmacion;

  /// Cuánto cambió el precio de la última semana frente a la anterior, en tanto por uno.
  ///
  /// [hasta]: día de corte (normalmente hoy); si no se indica, el último precio reportado
  /// Devuelve 0,12 si subió un 12 %, −0,05 si bajó un 5 %, o null si falta alguna de las dos semanas
  static double? variacionSemanal(List<RegistroPrecio> registros, {DateTime? hasta}) {
    if (registros.isEmpty) return null;
    final corte = hasta ?? registros.map((r) => r.fecha).reduce((a, b) => a.isAfter(b) ? a : b);
    final haceUnaSemana = corte.subtract(const Duration(days: 7));
    final haceDos = corte.subtract(const Duration(days: 14));

    final semana = registros.where((r) => r.fecha.isAfter(haceUnaSemana)).map((r) => r.precio).toList();
    final anterior = registros
        .where((r) => r.fecha.isAfter(haceDos) && !r.fecha.isAfter(haceUnaSemana))
        .map((r) => r.precio)
        .toList();
    if (semana.isEmpty || anterior.isEmpty) return null;

    final ahora = mediana(semana);
    final antes = mediana(anterior);
    if (antes == 0) return null;
    return (ahora - antes) / antes;
  }

  /// Ordena la tabla por lo que escoja el usuario; al comparar precios se usa el precio típico.
  static List<EstadisticaProducto> ordenar(List<EstadisticaProducto> filas, OrdenTabla orden,
      {bool ascendente = false}) {
    final ordenadas = [...filas];
    ordenadas.sort(switch (orden) {
      OrdenTabla.precio => (a, b) => a.precioTipico.compareTo(b.precioTipico),
      OrdenTabla.nombre => (a, b) => a.producto.nombre.compareTo(b.producto.nombre),
      OrdenTabla.reportes => (a, b) => a.reportes.compareTo(b.reportes),
      OrdenTabla.variacion => (a, b) =>
          (a.variacionSemanal ?? 0).compareTo(b.variacionSemanal ?? 0),
      OrdenTabla.reciente => (a, b) => a.ultimo.fecha.compareTo(b.ultimo.fecha),
    });
    return ascendente ? ordenadas : ordenadas.reversed.toList();
  }

  static EstadisticaProducto _resumir(List<RegistroPrecio> registros, DateTime? hasta) {
    final masBarato = registros.reduce((a, b) => b.precio < a.precio ? b : a);
    final masCaro = registros.reduce((a, b) => b.precio > a.precio ? b : a);
    final ultimo = registros.reduce((a, b) => b.fecha.isAfter(a.fecha) ? b : a);
    final precios = registros.map((r) => r.precio).toList();
    final suma = precios.reduce((a, b) => a + b);
    return EstadisticaProducto(
      producto: registros.first.producto,
      unidad: registros.first.unidad,
      reportes: registros.length,
      reportantes: registros.map((r) => r.reportadoPor).toSet().length,
      masBarato: masBarato,
      masCaro: masCaro,
      ultimo: ultimo,
      promedio: (suma / registros.length).round(),
      mediana: mediana(precios),
      atipicos: atipicos(registros),
      variacionSemanal: variacionSemanal(registros, hasta: hasta),
    );
  }
}
