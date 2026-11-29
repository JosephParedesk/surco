/// Convierte lo que se está viendo en el tablero en las hojas del archivo de Excel.
///
/// El libro sale con lo que haya puesto el usuario en los filtros: el periodo, la categoría, el
/// mercado, la unidad y la búsqueda. Por eso el título dice en palabras qué se bajó —"Precios de
/// tomate en la Plaza de Mercado de Valle Alto, último mes"—: un archivo suelto en la carpeta de
/// descargas, sin ese título, no se sabe de qué era.
library;

import 'domain/model/estadistica_producto.dart';
import 'domain/model/filtros.dart';
import 'domain/model/producto.dart';
import 'domain/model/registro_precio.dart';
import 'libro_excel.dart';
import 'ui/formatos.dart';

/// Cada pestaña que se puede pedir.
enum HojaDescargada {
  resumen('Resumen por producto', 'Una fila por producto: precio típico, el más bajo y el más alto.'),
  historial('Historial de reportes', 'Todos los precios reportados, uno por fila, con su fecha.'),
  mercados('Comparación por mercado', 'Cuánto vale cada producto en cada mercado.');

  const HojaDescargada(this.titulo, this.ayuda);
  final String titulo;
  final String ayuda;
}

/// Lo que el libro necesita saber. Son los mismos datos que ya están en pantalla.
class DatosParaDescargar {
  const DatosParaDescargar({
    required this.hojas,
    required this.filtros,
    required this.ahora,
    required this.estadisticas,
    required this.historial,
    required this.mapaDeCalor,
    required this.mercados,
  });

  final Set<HojaDescargada> hojas;
  final Filtros filtros;
  final DateTime ahora;
  final List<EstadisticaProducto> estadisticas;

  /// Todos los precios que pasaron el filtro, del más reciente al más antiguo.
  final List<RegistroPrecio> historial;

  final Map<EstadisticaProducto, Map<Mercado, int>> mapaDeCalor;
  final List<Mercado> mercados;
}

/// De qué es el archivo, en una frase: "Precios de tomate en la Plaza de Mercado, último mes".
String tituloDeDescarga(Filtros filtros) {
  final texto = filtros.texto.trim();
  final que = texto.isNotEmpty
      ? 'Precios de $texto'
      : filtros.categoria != null
          ? 'Precios de ${filtros.categoria!.nombre.toLowerCase()}'
          : 'Precios de los productos';
  final donde =
      filtros.mercado != null ? filtros.mercado!.nombre : 'los mercados de Valle Alto';
  // "Todo" no es un periodo: es que no se recortó nada.
  final cuando = filtros.rango.desde == null && filtros.rango.hasta == null
      ? 'todo el historial'
      : filtros.rango.nombre.toLowerCase();
  final unidad = filtros.unidad != null ? ' por ${filtros.unidad!.singular}' : '';
  return '$que$unidad en $donde, $cuando';
}

/// El nombre del archivo que queda en la carpeta de descargas.
String nombreDeArchivo(Filtros filtros, DateTime ahora) {
  final fecha = '${ahora.year}-${_dos(ahora.month)}-${_dos(ahora.day)}';
  return '${_comoNombreDeArchivo(tituloDeDescarga(filtros))}-$fecha.xlsx';
}

/// Las hojas del libro, en el orden en que quedan las pestañas.
List<Hoja> armarHojas(DatosParaDescargar datos) {
  final titulo = tituloDeDescarga(datos.filtros);
  final subtitulo = 'Surco · '
      'descargado el ${formatearDia(datos.ahora)} de ${datos.ahora.year} '
      'a las ${formatearHora(datos.ahora)}';

  return [
    for (final hoja in HojaDescargada.values)
      if (datos.hojas.contains(hoja))
        Hoja(
          nombre: hoja == HojaDescargada.resumen
              ? 'Resumen'
              : hoja == HojaDescargada.historial
                  ? 'Historial'
                  : 'Por mercado',
          titulo: titulo,
          subtitulo: subtitulo,
          encabezados: switch (hoja) {
            HojaDescargada.resumen => _encabezadosResumen,
            HojaDescargada.historial => _encabezadosHistorial,
            HojaDescargada.mercados => _encabezadosMercados(datos.mercados),
          },
          filas: switch (hoja) {
            HojaDescargada.resumen => _filasResumen(datos.estadisticas),
            HojaDescargada.historial => _filasHistorial(datos.historial),
            HojaDescargada.mercados => _filasMercados(datos.mapaDeCalor, datos.mercados),
          },
        ),
  ];
}

const _encabezadosResumen = [
  'Producto',
  'Categoría',
  'Unidad',
  'Precio típico',
  'Cálculo',
  'Reportes',
  'Personas',
  'Más bajo',
  'Mercado más bajo',
  'Fecha más bajo',
  'Más alto',
  'Mercado más alto',
  'Fecha más alto',
  'Variación semanal',
  'Último precio',
  'Último reporte',
];

List<List<Celda>> _filasResumen(List<EstadisticaProducto> estadisticas) => [
      for (final e in estadisticas)
        [
          Celda.texto(e.producto.nombre),
          Celda.texto(e.producto.categoria.nombre),
          Celda.texto(e.unidad.singular),
          Celda.dinero(e.precioTipico),
          // Con pocos reportes se usa la mediana, que no se deja llevar por un dato raro.
          Celda.apagado(e.pocosReportes ? 'mediana' : 'promedio'),
          Celda.numero(e.reportes),
          Celda.numero(e.reportantes),
          Celda.dinero(e.masBarato.precio),
          Celda.texto(e.masBarato.mercado.nombre),
          Celda.fecha(e.masBarato.fecha),
          Celda.dinero(e.masCaro.precio),
          Celda.texto(e.masCaro.mercado.nombre),
          Celda.fecha(e.masCaro.fecha),
          Celda.porcentaje(e.variacionSemanal),
          Celda.dinero(e.ultimo.precio),
          Celda.fecha(e.ultimo.fecha),
        ],
    ];

const _encabezadosHistorial = [
  'Fecha',
  'Producto',
  'Categoría',
  'Unidad',
  'Mercado',
  'Precio',
  'Frente al anterior',
  'Reportado por',
];

List<List<Celda>> _filasHistorial(List<RegistroPrecio> registros) => [
      for (final r in registros)
        [
          Celda.fechaHora(r.fecha),
          Celda.texto(r.producto.nombre),
          Celda.texto(r.producto.categoria.nombre),
          Celda.texto(r.unidad.singular),
          Celda.texto(r.mercado.nombre),
          Celda.dinero(r.precio),
          Celda.apagado(switch (r.tendencia) {
            Tendencia.subio => 'Subió',
            Tendencia.bajo => 'Bajó',
            Tendencia.igual => 'Igual',
          }),
          Celda.texto(r.reportadoPor),
        ],
    ];

List<String> _encabezadosMercados(List<Mercado> mercados) =>
    ['Producto', 'Unidad', for (final m in mercados) m.nombre, 'Más barato en', 'Diferencia'];

List<List<Celda>> _filasMercados(
  Map<EstadisticaProducto, Map<Mercado, int>> mapa,
  List<Mercado> mercados,
) =>
    [
      for (final entrada in mapa.entries)
        () {
          final precios = entrada.value;
          final conDato = precios.entries.toList();
          // Con un solo mercado no hay nada que comparar: se deja la fila sin "más barato".
          conDato.sort((a, b) => a.value.compareTo(b.value));
          return [
            Celda.texto(entrada.key.producto.nombre),
            Celda.texto(entrada.key.unidad.singular),
            for (final m in mercados) Celda.dinero(precios[m]),
            Celda.texto(conDato.length < 2 ? null : conDato.first.key.nombre),
            Celda.dinero(conDato.length < 2 ? null : conDato.last.value - conDato.first.value),
          ];
        }(),
    ];

String _dos(int n) => n.toString().padLeft(2, '0');

/// "Precios de tomate en la Plaza, último mes" -> "precios-de-tomate-en-la-plaza-último-mes".
String _comoNombreDeArchivo(String titulo) {
  const con = 'áéíóúüñ';
  const sin = 'aeiouun';
  final buffer = StringBuffer();
  for (final letra in titulo.toLowerCase().split('')) {
    final tilde = con.indexOf(letra);
    final limpia = tilde >= 0 ? sin[tilde] : letra;
    if (RegExp(r'[a-z0-9]').hasMatch(limpia)) {
      buffer.write(limpia);
    } else if (!buffer.toString().endsWith('-')) {
      buffer.write('-');
    }
  }
  final nombre = buffer.toString().replaceAll(RegExp(r'^-|-$'), '');
  return nombre.length <= 70 ? nombre : nombre.substring(0, 70).replaceAll(RegExp(r'-$'), '');
}
