import 'package:flutter_test/flutter_test.dart';
import 'package:tablero/domain/model/filtros.dart';
import 'package:tablero/domain/model/producto.dart';
import 'package:tablero/domain/model/rango_fechas.dart';
import 'package:tablero/domain/model/registro_precio.dart';
import 'package:tablero/domain/usecase/consultar_estadisticas.dart';

import 'falsos.dart';

/// HU-10: los filtros del tablero recortan los precios antes de calcular cualquier estadística.
void main() {
  const acopio = Mercado(id: 4, nombre: 'Acopio de la vereda');
  final hoy = DateTime(2026, 10, 4);

  RegistroPrecio precio(Producto producto, Unidad unidad, int valor, Mercado mercado, int diasAtras) =>
      RegistroPrecio(
        id: valor,
        producto: producto,
        mercado: mercado,
        unidad: unidad,
        precio: valor,
        tendencia: Tendencia.igual,
        reportadoPor: 'Don Jorge',
        fecha: hoy.subtract(Duration(days: diasAtras)),
      );

  final registros = [
    precio(papa, bulto, 95000, plaza, 1),
    precio(papa, canastilla, 12000, plaza, 2),
    precio(papa, bulto, 80000, acopio, 20),
    precio(mora, canastilla, 42000, acopio, 3),
  ];

  List<RegistroPrecio> conFiltros(Filtros filtros) => filtros.aplicar(registros, ahora: hoy);

  test('sin filtros no se recorta nada', () {
    expect(conFiltros(const Filtros()), hasLength(4));
    expect(const Filtros().sinRecortes, isTrue);
  });

  test('por mercado', () {
    final soloAcopio = conFiltros(const Filtros(mercado: acopio));

    expect(soloAcopio, hasLength(2));
    expect(soloAcopio.every((r) => r.mercado == acopio), isTrue);
  });

  test('por unidad: el mismo producto en bulto y en canastilla son cosas distintas', () {
    expect(conFiltros(Filtros(unidad: bulto)), hasLength(2));
    expect(conFiltros(Filtros(unidad: canastilla)), hasLength(2));
  });

  test('por nombre, tolerando tildes, mayúsculas y plurales', () {
    expect(conFiltros(const Filtros(texto: 'PAPAS')), hasLength(3));
    expect(conFiltros(const Filtros(texto: 'mor')), hasLength(1));
    expect(conFiltros(const Filtros(texto: 'zanahoria')), isEmpty);
  });

  test('solo lo reciente deja fuera lo de hace más de una semana', () {
    final recientes = conFiltros(const Filtros(soloRecientes: true));

    expect(recientes, hasLength(3));
    expect(recientes.any((r) => r.precio == 80000), isFalse); // el de hace 20 días
  });

  test('los filtros se combinan', () {
    final filtros = Filtros(
      rango: RangoFechas.ultimaSemana(hoy),
      categoria: papa.categoria,
      unidad: bulto,
      mercado: plaza,
    );

    expect(conFiltros(filtros).single.precio, 95000);
    expect(filtros.sinRecortes, isFalse);
  });

  test('quitar un filtro no borra los demás', () {
    final filtros = Filtros(categoria: papa.categoria, unidad: bulto).copiarCon(limpiarUnidad: true);

    expect(filtros.unidad, isNull);
    expect(filtros.categoria, papa.categoria);
  });

  group('orden de la tabla', () {
    final filas = ConsultarEstadisticas.porProducto(registros);

    test('por precio, de mayor a menor y al revés', () {
      expect(ConsultarEstadisticas.ordenar(filas, OrdenTabla.precio).first.precioTipico,
          filas.map((f) => f.precioTipico).reduce((a, b) => a > b ? a : b));
      expect(ConsultarEstadisticas.ordenar(filas, OrdenTabla.precio, ascendente: true).first.precioTipico,
          filas.map((f) => f.precioTipico).reduce((a, b) => a < b ? a : b));
    });

    test('por nombre del producto', () {
      final porNombre = ConsultarEstadisticas.ordenar(filas, OrdenTabla.nombre, ascendente: true);

      expect(porNombre.first.producto.nombre, 'Mora');
    });

    test('por cuántas veces se ha reportado', () {
      final porReportes = ConsultarEstadisticas.ordenar(filas, OrdenTabla.reportes);

      expect(porReportes.first.reportes, 2); // la papa por bulto, con dos reportes
    });
  });
}
