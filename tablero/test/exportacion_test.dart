import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tablero/domain/model/filtros.dart';
import 'package:tablero/domain/model/producto.dart';
import 'package:tablero/domain/model/rango_fechas.dart';
import 'package:tablero/domain/model/registro_precio.dart';
import 'package:tablero/domain/usecase/consultar_estadisticas.dart';
import 'package:tablero/exportacion.dart';
import 'package:tablero/libro_excel.dart';

import 'falsos.dart';

/// El archivo que se baja tiene que decir de qué es y traer lo que la persona pidió: el resumen,
/// el historial completo o la comparación entre mercados.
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

  DatosParaDescargar datos(Set<HojaDescargada> hojas, {Filtros filtros = const Filtros()}) =>
      DatosParaDescargar(
        hojas: hojas,
        filtros: filtros,
        ahora: hoy,
        estadisticas: estadisticas,
        historial: registros,
        mapaDeCalor: ConsultarEstadisticas.porProductoYMercado(registros, hasta: hoy),
        mercados: const [plaza, acopio],
      );

  group('el título dice de qué es el archivo', () {
    test('con la búsqueda, el mercado y el periodo puestos', () {
      final filtros = Filtros(
        texto: 'tomate',
        mercado: plaza,
        rango: RangoFechas.ultimoMes(hoy),
      );

      expect(tituloDeDescarga(filtros),
          'Precios de tomate en Plaza de Mercado de Valle Alto, último mes');
    });

    test('sin filtros habla de todos los productos y de todo el historial', () {
      expect(tituloDeDescarga(const Filtros()),
          'Precios de los productos en los mercados de Valle Alto, todo el historial');
    });

    test('con categoría y unidad', () {
      expect(tituloDeDescarga(Filtros(categoria: frutas, unidad: canastilla)),
          'Precios de frutas por canastilla en los mercados de Valle Alto, todo el historial');
    });

    test('el nombre del archivo sale del título, sin tildes ni signos', () {
      final filtros = Filtros(texto: 'Mora', mercado: plaza, rango: RangoFechas.ultimaSemana(hoy));

      expect(nombreDeArchivo(filtros, hoy),
          'precios-de-mora-en-plaza-de-mercado-de-valle-alto-ultima-semana-2026-10-11.xlsx');
    });
  });

  test('solo se arman las hojas que se escogieron', () {
    final hojas = armarHojas(datos({HojaDescargada.historial}));

    expect(hojas.map((h) => h.nombre), ['Historial']);
    expect(hojas.single.filas, hasLength(registros.length), reason: 'todos los reportes, no un resumen');
  });

  test('las pestañas quedan en el orden de la lista', () {
    final hojas = armarHojas(datos(HojaDescargada.values.toSet()));

    expect(hojas.map((h) => h.nombre), ['Resumen', 'Historial', 'Por mercado']);
    for (final hoja in hojas) {
      expect(hoja.titulo, contains('Precios de'));
      expect(hoja.subtitulo, contains('Surco'));
      for (final fila in hoja.filas) {
        expect(fila, hasLength(hoja.encabezados.length), reason: 'fila torcida en ${hoja.nombre}');
      }
    }
  });

  test('el precio va como número, no como texto, para poder sumarlo en Excel', () {
    final resumen = armarHojas(datos({HojaDescargada.resumen})).single;
    final papaFila = resumen.filas.firstWhere((f) => f[0].valor == 'Papa');

    // $95.000 es el más reciente y $80.000 el más bajo; la columna 4 es el precio típico.
    expect(papaFila[3].valor, isA<int>());
    expect(papaFila[3].formato, Formato.dinero);
    expect(papaFila[7].valor, 80000, reason: 'el más bajo es el del acopio');
    expect(papaFila[8].valor, 'Acopio de la vereda');
  });

  test('la comparación por mercado trae una columna por mercado y señala el más barato', () {
    final hoja = armarHojas(datos({HojaDescargada.mercados})).single;

    expect(hoja.encabezados,
        ['Producto', 'Unidad', 'Plaza de Mercado de Valle Alto', 'Acopio de la vereda',
          'Más barato en', 'Diferencia']);
    final papaFila = hoja.filas.firstWhere((f) => f[0].valor == 'Papa');
    expect(papaFila[4].valor, 'Acopio de la vereda');
    expect(papaFila[5].valor, 22500, reason: '102.500 en la plaza contra 80.000 en el acopio');
  });

  group('el libro de Excel', () {
    test('es un ZIP con las partes que Excel pide', () {
      final bytes = armarXlsx(armarHojas(datos({HojaDescargada.resumen})));
      // Los archivos van sin comprimir, así que el XML se lee tal cual dentro del paquete.
      final crudo = latin1.decode(bytes);

      expect(bytes.sublist(0, 2), [0x50, 0x4B], reason: 'la firma "PK" de todo ZIP');
      for (final parte in [
        '[Content_Types].xml',
        '_rels/.rels',
        'xl/workbook.xml',
        'xl/styles.xml',
        'xl/worksheets/sheet1.xml',
      ]) {
        expect(crudo, contains(parte));
      }
      expect(crudo, isNot(contains('xl/media/logo.png')), reason: 'sin logo no se mete la imagen');
    });

    test('con logo se agrega el dibujo y la imagen', () {
      final bytes = armarXlsx(armarHojas(datos({HojaDescargada.resumen})), logo: _pngDePrueba);
      final crudo = latin1.decode(bytes);

      expect(crudo, contains('xl/media/logo.png'));
      expect(crudo, contains('xl/drawings/drawing1.xml'));
      expect(crudo, contains('<drawing r:id="rId1"/>'));
    });

    test('el nombre de quien reporta no se cuela como XML', () {
      final conEtiqueta = RegistroPrecio(
        id: 1,
        producto: papa,
        mercado: plaza,
        unidad: bulto,
        precio: 1000,
        tendencia: Tendencia.igual,
        reportadoPor: 'Rosa & <Pedro>',
        fecha: hoy,
      );
      final bytes = armarXlsx(armarHojas(DatosParaDescargar(
        hojas: const {HojaDescargada.historial},
        filtros: const Filtros(),
        ahora: hoy,
        estadisticas: estadisticas,
        historial: [conEtiqueta],
        mapaDeCalor: const {},
        mercados: const [plaza],
      )));
      final crudo = utf8.decode(bytes, allowMalformed: true);

      expect(crudo, contains('Rosa &amp; &lt;Pedro&gt;'));
    });
  });
}

/// Un PNG de un píxel: alcanza para comprobar que la imagen entra en el paquete.
final _pngDePrueba = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==');
