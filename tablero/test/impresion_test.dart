import 'package:flutter_test/flutter_test.dart';
import 'package:tablero/domain/model/producto.dart';
import 'package:tablero/domain/model/registro_precio.dart';
import 'package:tablero/domain/usecase/consultar_estadisticas.dart';
import 'package:tablero/impresion.dart';

import 'falsos.dart';

/// La hoja que se imprime no es una foto de la pantalla: es un documento aparte, con las secciones
/// que el usuario escogió. Estas pruebas cuidan que salga lo que se pidió y nada más.
void main() {
  const acopio = Mercado(id: 4, nombre: 'Acopio de la vereda');
  final hoy = DateTime(2026, 10, 11, 10, 20);

  RegistroPrecio precio(Producto producto, Unidad unidad, int valor, Mercado mercado, int diasAtras) =>
      RegistroPrecio(
        id: valor,
        producto: producto,
        mercado: mercado,
        unidad: unidad,
        precio: valor,
        tendencia: Tendencia.igual,
        reportadoPor: 'Rosa Delgado',
        fecha: hoy.subtract(Duration(days: diasAtras)),
      );

  final registros = [
    precio(papa, bulto, 95000, plaza, 1),
    precio(papa, bulto, 80000, acopio, 3),
    precio(papa, bulto, 110000, plaza, 6),
    precio(mora, canastilla, 42000, plaza, 2),
    precio(mora, canastilla, 38000, acopio, 4),
  ];
  final estadisticas = ConsultarEstadisticas.porProducto(registros, hasta: hoy);

  DatosParaImprimir datos(Set<SeccionImpresa> secciones) => DatosParaImprimir(
        secciones: secciones,
        filtros: 'Viendo: último mes · ordenado por precio',
        ahora: hoy,
        estadisticas: estadisticas,
        seleccionada: estadisticas.first,
        porCategoria: ConsultarEstadisticas.reportesPorCategoria(registros),
        porMercado: ConsultarEstadisticas.precioTipicoPorMercado(
            registros, estadisticas.first.producto, estadisticas.first.unidad),
        mapaDeCalor: ConsultarEstadisticas.porProductoYMercado(registros, hasta: hoy),
        mercados: const [plaza, acopio],
        ultimos: registros.take(3).toList(),
      );

  test('la hoja lleva el encabezado con lo que se está mirando y cuándo se imprimió', () {
    final html = armarHtmlImpresion(datos({SeccionImpresa.tabla}));

    expect(html, startsWith('<!doctype html>'));
    expect(html, contains('Tablero de precios'));
    expect(html, contains('Viendo: último mes · ordenado por precio'));
    expect(html, contains('Impreso el 11 oct de 2026'));
    expect(html, contains('desde la aplicación móvil Surco'));
  });

  test('solo sale lo que se escogió', () {
    final soloTabla = armarHtmlImpresion(datos({SeccionImpresa.tabla}));

    expect(soloTabla, contains('Tabla de precios'));
    expect(soloTabla, isNot(contains('Dónde está más barato')));
    expect(soloTabla, isNot(contains('Reportes por categoría')));
    expect(soloTabla, isNot(contains('Últimos precios reportados')));
  });

  test('con todas las secciones salen todas, en el orden del tablero', () {
    final html = armarHtmlImpresion(datos(SeccionImpresa.values.toSet()));

    final posiciones = SeccionImpresa.values.map((s) => html.indexOf(s.titulo)).toList();
    expect(posiciones.every((p) => p > 0), isTrue, reason: 'falta alguna sección: $posiciones');
    for (var i = 1; i < posiciones.length; i++) {
      expect(posiciones[i], greaterThan(posiciones[i - 1]), reason: 'las secciones salieron desordenadas');
    }
  });

  test('el mapa de colores marca el mercado más barato y el más caro de cada fila', () {
    final html = armarHtmlImpresion(datos({SeccionImpresa.mapaDeCalor}));

    // La papa: $80.000 en el acopio (más barato) y $102.500 en la plaza (más caro).
    expect(html, contains('class="barato">↓ \$80.000'));
    expect(html, contains('class="caro">↑ \$102.500'));
  });

  test('la tabla dice si el precio típico es promedio o mediana', () {
    final html = armarHtmlImpresion(datos({SeccionImpresa.tabla}));

    // Con tres reportes todavía se usa la mediana, que no se deja llevar por un dato raro.
    expect(html, contains('mediana'));
  });

  test('una sección sin datos no deja un título suelto en la hoja', () {
    final vacio = DatosParaImprimir(
      secciones: SeccionImpresa.values.toSet(),
      filtros: 'Viendo: todo',
      ahora: hoy,
      estadisticas: const [],
      seleccionada: null,
      porCategoria: const {},
      porMercado: const {},
      mapaDeCalor: const {},
      mercados: const [plaza],
      ultimos: const [],
    );

    final html = armarHtmlImpresion(vacio);

    expect(html, isNot(contains('<h2>')));
  });

  test('el texto del productor no se cuela como HTML', () {
    final conEtiqueta = RegistroPrecio(
      id: 1,
      producto: papa,
      mercado: plaza,
      unidad: bulto,
      precio: 1000,
      tendencia: Tendencia.igual,
      reportadoPor: '<script>alert(1)</script>',
      fecha: hoy,
    );
    final html = armarHtmlImpresion(DatosParaImprimir(
      secciones: {SeccionImpresa.ultimos},
      filtros: 'Viendo: todo',
      ahora: hoy,
      estadisticas: estadisticas,
      seleccionada: null,
      porCategoria: const {},
      porMercado: const {},
      mapaDeCalor: const {},
      mercados: const [plaza],
      ultimos: [conEtiqueta],
    ));

    expect(html, isNot(contains('<script>')));
    expect(html, contains('&lt;script&gt;'));
  });
}
