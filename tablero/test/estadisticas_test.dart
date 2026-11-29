import 'package:flutter_test/flutter_test.dart';
import 'package:tablero/domain/model/producto.dart';
import 'package:tablero/domain/model/rango_fechas.dart';
import 'package:tablero/domain/model/registro_precio.dart';
import 'package:tablero/domain/usecase/consultar_estadisticas.dart';

import 'falsos.dart';

/// HU-10: los resúmenes del tablero web se calculan en el dominio, sin Flutter ni red.
void main() {
  const acopio = Mercado(id: 4, nombre: 'Acopio de la vereda');

  RegistroPrecio precio(Producto producto, Unidad unidad, int valor, Mercado mercado, DateTime fecha) => RegistroPrecio(
        id: valor,
        producto: producto,
        mercado: mercado,
        unidad: unidad,
        precio: valor,
        tendencia: Tendencia.igual,
        reportadoPor: 'Don Jorge',
        fecha: fecha,
      );

  final registros = [
    precio(papa, bulto, 95000, plaza, DateTime(2026, 9, 28)),
    precio(papa, bulto, 80000, acopio, DateTime(2026, 9, 25)),
    precio(papa, bulto, 110000, plaza, DateTime(2026, 9, 20)),
    precio(mora, canastilla, 42000, plaza, DateTime(2026, 9, 27)),
    precio(mora, canastilla, 38000, acopio, DateTime(2026, 9, 26)),
  ];

  group('resumen por producto', () {
    test('calcula reportes, mínimo, máximo, último y promedio', () {
      final papaResumen = ConsultarEstadisticas.porProducto(registros).first;

      expect(papaResumen.producto, papa);
      expect(papaResumen.unidad, bulto);
      expect(papaResumen.reportes, 3);
      expect(papaResumen.masBarato.precio, 80000);
      expect(papaResumen.masBarato.mercado, acopio);
      expect(papaResumen.masBarato.fecha, DateTime(2026, 9, 25));
      expect(papaResumen.masCaro.precio, 110000);
      expect(papaResumen.masCaro.fecha, DateTime(2026, 9, 20));
      expect(papaResumen.ultimo.precio, 95000); // el más reciente, no el mayor
      expect(papaResumen.promedio, 95000);
      expect(papaResumen.diferencia, 30000);
    });

    test('ordena del promedio más alto al más bajo', () {
      expect(ConsultarEstadisticas.porProducto(registros).map((e) => e.producto.nombre), ['Papa', 'Mora']);
    });

    test('no mezcla unidades distintas del mismo producto', () {
      final conKilos = [...registros, precio(papa, canastilla, 5000, plaza, DateTime(2026, 9, 28))];

      final resumenes = ConsultarEstadisticas.porProducto(conKilos).where((e) => e.producto == papa).toList();

      expect(resumenes, hasLength(2));
      expect(resumenes.map((e) => e.unidad.singular), containsAll(['bulto', 'canastilla']));
    });
  });

  group('preguntas del tablero', () {
    test('cuál es el producto más caro y el más barato de una categoría', () {
      expect(ConsultarEstadisticas.masCaro(registros, categoria: frutas)?.producto, mora);
      expect(ConsultarEstadisticas.masCaro(registros)?.producto, papa);
      expect(ConsultarEstadisticas.masBarato(registros)?.producto, mora);
    });

    test('cuál varía más de precio entre mercados y días', () {
      expect(ConsultarEstadisticas.masVariable(registros)?.producto, papa);
    });

    test('promedio por mercado de un producto', () {
      final promedios = ConsultarEstadisticas.precioTipicoPorMercado(registros, papa, bulto);

      expect(promedios[plaza], 102500); // (95.000 + 110.000) / 2
      expect(promedios[acopio], 80000);
    });

    test('sin registros no falla y devuelve listas vacías', () {
      expect(ConsultarEstadisticas.porProducto(const []), isEmpty);
      expect(ConsultarEstadisticas.masCaro(const []), isNull);
      expect(ConsultarEstadisticas.masVariable(const []), isNull);
    });
  });

  group('datos del tablero en vivo', () {
    test('cuenta cuántos precios se han reportado en cada categoría', () {
      final conteo = ConsultarEstadisticas.reportesPorCategoria(registros);

      expect(conteo[papa.categoria], 3);
      expect(conteo[mora.categoria], 2);
    });

    test('la actividad por día incluye los días sin reportes', () {
      final dias = ConsultarEstadisticas.reportesPorDia(registros, hasta: DateTime(2026, 9, 28), dias: 4);

      expect(dias.map((d) => d.dia.day), [25, 26, 27, 28]);
      expect(dias.map((d) => d.reportes), [1, 1, 1, 1]);
    });

    test('la actividad por día se puede filtrar por categoría', () {
      final dias = ConsultarEstadisticas.reportesPorDia(registros,
          hasta: DateTime(2026, 9, 28), dias: 4, categoria: frutas);

      expect(dias.map((d) => d.reportes), [0, 1, 1, 0]);
    });

    test('la serie diaria promedia los precios de cada día, del más viejo al más nuevo', () {
      final serie = ConsultarEstadisticas.serieDiaria(
          [...registros, precio(papa, bulto, 85000, acopio, DateTime(2026, 9, 20))], papa, bulto);

      expect(serie.map((p) => p.dia.day), [20, 25, 28]);
      expect(serie.map((p) => p.promedio), [97500, 80000, 95000]); // el 20: (110.000 + 85.000) / 2
    });
  });

  group('confianza en el dato (HU-11)', () {
    test('cuenta cuántas personas distintas reportaron, no solo cuántos reportes', () {
      final resumen = ConsultarEstadisticas.porProducto(registros).first;

      expect(resumen.reportes, 3);
      expect(resumen.reportantes, 1); // los tres los reportó Don Jorge
    });

    test('la mediana no se deja llevar por un precio mal digitado', () {
      // Alguien escribió 950.000 en vez de 95.000.
      final conError = [...registros, precio(papa, bulto, 950000, plaza, DateTime(2026, 9, 29))];

      final resumen = ConsultarEstadisticas.porProducto(conError).first;

      expect(resumen.promedio, greaterThan(300000)); // el promedio queda inservible
      expect(resumen.mediana, 102500); // la mediana se mantiene en el rango real
    });

    test('marca el precio disparatado como atípico en vez de borrarlo', () {
      final conVarios = [
        ...registros,
        precio(papa, bulto, 90000, plaza, DateTime(2026, 9, 21)),
        precio(papa, bulto, 100000, plaza, DateTime(2026, 9, 22)),
        precio(papa, bulto, 105000, plaza, DateTime(2026, 9, 23)),
        precio(papa, bulto, 950000, plaza, DateTime(2026, 9, 29)), // dedo pegado en el teclado
      ];

      final resumen = ConsultarEstadisticas.porProducto(conVarios).first;

      expect(resumen.reportes, 7); // sigue contándose
      expect(resumen.atipicos.map((r) => r.precio), [950000]);
      expect(resumen.esAtipico(resumen.masCaro), isTrue);
    });

    test('con menos de seis reportes no se señala nada como atípico', () {
      expect(ConsultarEstadisticas.atipicos(registros.take(5).toList()), isEmpty);
    });

    test('un precio queda confirmado cuando otra persona reporta uno parecido en 48 horas', () {
      final lunes = DateTime(2026, 9, 28, 8);
      RegistroPrecio de(int id, String quien, int valor, Duration despues, {Mercado mercado = plaza}) =>
          RegistroPrecio(
            id: id,
            producto: papa,
            mercado: mercado,
            unidad: bulto,
            precio: valor,
            tendencia: Tendencia.igual,
            reportadoPor: quien,
            fecha: lunes.add(despues),
          );
      Set<int> confirmados(List<RegistroPrecio> rs) => ConsultarEstadisticas.confirmados(rs);
      const ya = Duration.zero;

      // Otra persona, un precio parecido y al día siguiente: se respaldan los dos.
      expect(confirmados([de(1, 'Doña Rosa', 100000, ya), de(2, 'Don Efraín', 108000, const Duration(hours: 30))]),
          {1, 2});
      // La misma persona no se confirma a sí misma.
      expect(confirmados([de(1, 'Doña Rosa', 100000, ya), de(2, 'Doña Rosa', 100000, ya)]), isEmpty);
      // Más de 48 horas de diferencia.
      expect(confirmados([de(1, 'Doña Rosa', 100000, ya), de(2, 'Don Efraín', 100000, const Duration(hours: 49))]),
          isEmpty);
      // Se aleja más del 10 %.
      expect(confirmados([de(1, 'Doña Rosa', 100000, ya), de(2, 'Don Efraín', 115000, ya)]), isEmpty);
      // Otro mercado no respalda: allá el precio puede ser otro.
      expect(confirmados([de(1, 'Doña Rosa', 100000, ya), de(2, 'Don Efraín', 100000, ya, mercado: acopio)]), isEmpty);
    });

    test('con pocos reportes el precio que se muestra es la mediana', () {
      final resumen = ConsultarEstadisticas.porProducto(registros).first;

      expect(resumen.pocosReportes, isTrue);
      expect(resumen.precioTipico, resumen.mediana);
    });
  });

  group('periodo que se está mirando', () {
    test('la última semana deja por fuera lo más viejo', () {
      final semana = RangoFechas.ultimaSemana(DateTime(2026, 9, 28));

      final resumenes = ConsultarEstadisticas.porProducto(registros, rango: semana);
      final papaResumen = resumenes.firstWhere((e) => e.producto == papa);

      expect(papaResumen.reportes, 2); // el del 20 de septiembre queda fuera
      expect(papaResumen.masCaro.precio, 95000);
    });

    test('un rango escogido a mano incluye los dos días de los extremos', () {
      final rango = RangoFechas.entre(DateTime(2026, 9, 20), DateTime(2026, 9, 25), nombre: 'prueba');

      final papaResumen = ConsultarEstadisticas.porProducto(registros, rango: rango).first;

      expect(papaResumen.reportes, 2);
      expect(papaResumen.masCaro.precio, 110000);
    });

    test('sin rango se miran todos los precios', () {
      expect(ConsultarEstadisticas.porProducto(registros, rango: RangoFechas.todo).first.reportes, 3);
    });
  });

  group('variación frente a la semana pasada', () {
    final hoy = DateTime(2026, 9, 28);
    final estaSemana = [
      precio(papa, bulto, 110000, plaza, hoy.subtract(const Duration(days: 1))),
      precio(papa, bulto, 110000, plaza, hoy.subtract(const Duration(days: 3))),
    ];
    final semanaPasada = [
      precio(papa, bulto, 100000, plaza, hoy.subtract(const Duration(days: 8))),
      precio(papa, bulto, 100000, plaza, hoy.subtract(const Duration(days: 10))),
    ];

    test('calcula cuánto subió respecto a la semana anterior', () {
      final variacion = ConsultarEstadisticas.variacionSemanal([...estaSemana, ...semanaPasada], hasta: hoy);

      expect(variacion, closeTo(0.10, 0.001)); // 100.000 -> 110.000
    });

    test('sin semana anterior con qué comparar no inventa un número', () {
      expect(ConsultarEstadisticas.variacionSemanal(estaSemana, hasta: hoy), isNull);
    });
  });

  test('el mapa de calor da el precio de cada producto en cada mercado', () {
    final mapa = ConsultarEstadisticas.porProductoYMercado(registros);
    final papaFila = mapa.keys.firstWhere((e) => e.producto == papa);

    expect(mapa[papaFila]![plaza], 102500); // mediana de 95.000 y 110.000
    expect(mapa[papaFila]![acopio], 80000);
  });
}
