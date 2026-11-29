/// Arma la hoja que se imprime, en HTML.
///
/// No se imprime la pantalla: lo que se ve en el navegador está hecho para una pantalla —fondos de
/// color, sombras, gráficas que se salen del papel— y al mandarlo a la impresora sale cortado y
/// gastando tinta. Aquí se arma un documento pensado para el papel: blanco, con las secciones que
/// el usuario escogió, en barras y tablas que se entienden impresas hasta en blanco y negro.
library;

import 'domain/model/estadistica_producto.dart';
import 'domain/model/producto.dart';
import 'domain/model/registro_precio.dart';
import 'ui/formatos.dart';

/// Cada pedazo del tablero que se puede mandar a la impresora.
enum SeccionImpresa {
  resumen('Resumen'),
  precioPorProducto('Precio por producto'),
  categorias('Reportes por categoría'),
  porMercado('Dónde se paga mejor'),
  mapaDeCalor('Dónde está más barato cada producto'),
  tabla('Tabla de precios'),
  ultimos('Últimos precios reportados');

  const SeccionImpresa(this.titulo);
  final String titulo;
}

/// Todo lo que la hoja necesita saber. Son los mismos datos que ya se ven en pantalla.
class DatosParaImprimir {
  const DatosParaImprimir({
    required this.secciones,
    required this.filtros,
    required this.ahora,
    required this.estadisticas,
    required this.seleccionada,
    required this.porCategoria,
    required this.porMercado,
    required this.mapaDeCalor,
    required this.mercados,
    required this.ultimos,
  });

  final Set<SeccionImpresa> secciones;

  /// Lo que se está mirando, tal como lo dice la barra de filtros.
  final String filtros;
  final DateTime ahora;
  final List<EstadisticaProducto> estadisticas;

  /// Producto escogido en la tabla: es el de "dónde se paga mejor".
  final EstadisticaProducto? seleccionada;
  final Map<Categoria, int> porCategoria;
  final Map<Mercado, int> porMercado;
  final Map<EstadisticaProducto, Map<Mercado, int>> mapaDeCalor;
  final List<Mercado> mercados;
  final List<RegistroPrecio> ultimos;
}

/// El documento completo, listo para mandar a la impresora o guardar como PDF.
String armarHtmlImpresion(DatosParaImprimir datos) {
  final cuerpo = StringBuffer();
  for (final seccion in SeccionImpresa.values) {
    if (!datos.secciones.contains(seccion)) continue;
    final html = switch (seccion) {
      SeccionImpresa.resumen => _resumen(datos),
      SeccionImpresa.precioPorProducto => _precioPorProducto(datos),
      SeccionImpresa.categorias => _categorias(datos),
      SeccionImpresa.porMercado => _porMercado(datos),
      SeccionImpresa.mapaDeCalor => _mapaDeCalor(datos),
      SeccionImpresa.tabla => _tabla(datos),
      SeccionImpresa.ultimos => _ultimos(datos),
    };
    if (html.isNotEmpty) cuerpo.writeln('<section>$html</section>');
  }

  return '''
<!doctype html>
<html lang="es">
<head>
<meta charset="utf-8">
<title>Tablero de precios · Surco</title>
<style>$_estilos</style>
</head>
<body>
<header>
  <div>
    <h1>Tablero de precios</h1>
    <p class="marca">Surco · precios reportados por la comunidad en Valle Alto</p>
  </div>
  <div class="cuando">
    <p>${_escapar(datos.filtros)}</p>
    <p>Impreso el ${formatearDia(datos.ahora)} de ${datos.ahora.year}, ${formatearHora(datos.ahora)}</p>
  </div>
</header>
${cuerpo.toString()}
<footer>
  Los precios los reporta la comunidad desde la aplicación móvil Surco
</footer>
</body>
</html>''';
}

// --------------------------------------------------------------------------- secciones

String _resumen(DatosParaImprimir datos) {
  if (datos.estadisticas.isEmpty) return '';
  final caro = datos.estadisticas.reduce((a, b) => a.precioTipico >= b.precioTipico ? a : b);
  final barato = datos.estadisticas.reduce((a, b) => a.precioTipico <= b.precioTipico ? a : b);
  final variable = datos.estadisticas.reduce((a, b) => a.diferencia >= b.diferencia ? a : b);
  final reportes = datos.estadisticas.fold(0, (suma, e) => suma + e.reportes);

  String tarjeta(String titulo, String valor, String nota) =>
      '<div class="tarjeta"><p class="rotulo">$titulo</p><p class="valor">$valor</p>'
      '<p class="nota">${_escapar(nota)}</p></div>';

  return '''
<h2>Resumen</h2>
<div class="tarjetas">
${tarjeta('LO MÁS CARO', formatearPrecio(caro.precioTipico), '${caro.producto.nombre}, por ${caro.unidad.singular}')}
${tarjeta('LO MÁS BARATO', formatearPrecio(barato.precioTipico), '${barato.producto.nombre}, por ${barato.unidad.singular}')}
${tarjeta('EL QUE MÁS VARÍA', formatearPrecio(variable.diferencia), '${variable.producto.nombre}: de ${formatearPrecio(variable.masBarato.precio)} a ${formatearPrecio(variable.masCaro.precio)}')}
${tarjeta('PRECIOS REPORTADOS', '$reportes', '${datos.estadisticas.length} productos')}
</div>''';
}

String _precioPorProducto(DatosParaImprimir datos) {
  if (datos.estadisticas.isEmpty) return '';
  final mayor = datos.estadisticas.map((e) => e.precioTipico).reduce((a, b) => a > b ? a : b);
  final filas = datos.estadisticas.map((e) => _barra(
        '${e.producto.nombre} (${e.unidad.singular})',
        formatearPrecio(e.precioTipico),
        e.precioTipico / mayor,
      ));
  return '''
<h2>Precio por producto</h2>
<p class="pie">El precio típico de cada producto. La barra compara entre productos de esta lista.</p>
<div class="barras">${filas.join()}</div>''';
}

String _categorias(DatosParaImprimir datos) {
  if (datos.porCategoria.isEmpty) return '';
  final total = datos.porCategoria.values.fold(0, (a, b) => a + b);
  final ordenadas = datos.porCategoria.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  final filas = ordenadas.map((e) => _barra(
        e.key.nombre,
        '${e.value}  (${(e.value * 100 / total).round()} %)',
        e.value / ordenadas.first.value,
      ));
  return '''
<h2>Reportes por categoría</h2>
<p class="pie">De qué productos habla más la comunidad. Son $total reportes en total.</p>
<div class="barras">${filas.join()}</div>''';
}

String _porMercado(DatosParaImprimir datos) {
  final producto = datos.seleccionada;
  if (producto == null || datos.porMercado.isEmpty) return '';
  final ordenados = datos.porMercado.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  final mejor = ordenados.first.value;
  final filas = ordenados.map((e) => _barra(e.key.nombre, formatearPrecio(e.value), e.value / mejor));
  final diferencia = mejor - ordenados.last.value;
  return '''
<h2>Dónde se paga mejor: ${_escapar(producto.producto.nombre)}</h2>
<p class="pie">Precio típico por ${_escapar(producto.unidad.singular)} en cada mercado.</p>
<div class="barras">${filas.join()}</div>
<p class="remate">Entre el mercado que mejor paga y el que menos hay ${formatearPrecio(diferencia)} de diferencia.</p>''';
}

String _mapaDeCalor(DatosParaImprimir datos) {
  if (datos.mapaDeCalor.isEmpty) return '';
  final encabezado = datos.mercados.map((m) => '<th>${_escapar(m.nombre)}</th>').join();
  final filas = StringBuffer();
  datos.mapaDeCalor.forEach((fila, precios) {
    if (precios.isEmpty) return;
    final valores = precios.values.toList()..sort();
    final minimo = valores.first;
    final maximo = valores.last;
    final celdas = datos.mercados.map((mercado) {
      final precio = precios[mercado];
      if (precio == null) return '<td class="vacia">—</td>';
      final clase = precio == minimo && minimo != maximo
          ? 'barato'
          : precio == maximo && minimo != maximo
              ? 'caro'
              : '';
      final marca = precio == minimo && minimo != maximo
          ? '↓ '
          : precio == maximo && minimo != maximo
              ? '↑ '
              : '';
      return '<td class="$clase">$marca${formatearPrecio(precio)}</td>';
    }).join();
    filas.writeln('<tr><th class="fila">${_escapar(fila.producto.nombre)} '
        '<span class="unidad">(${_escapar(fila.unidad.singular)})</span></th>$celdas</tr>');
  });
  return '''
<h2>Dónde está más barato cada producto</h2>
<p class="pie">↓ el mercado más barato de esa fila, ↑ el más caro. El número es el precio típico.</p>
<table class="calor"><thead><tr><th class="fila"></th>$encabezado</tr></thead><tbody>$filas</tbody></table>''';
}

String _tabla(DatosParaImprimir datos) {
  if (datos.estadisticas.isEmpty) return '';
  final filas = datos.estadisticas.map((e) => '''
<tr>
  <td>${_escapar(e.producto.nombre)}</td>
  <td>${_escapar(e.unidad.singular)}</td>
  <td class="n">${e.reportes}<span class="unidad"> · ${e.reportantes} personas</span></td>
  <td class="n barato">${formatearPrecio(e.masBarato.precio)}</td>
  <td class="n caro">${formatearPrecio(e.masCaro.precio)}</td>
  <td class="n"><strong>${formatearPrecio(e.precioTipico)}</strong>
    <span class="unidad">${e.pocosReportes ? 'mediana' : 'promedio'}</span></td>
  <td class="n">${e.variacionSemanal == null ? '—' : '${e.variacionSemanal! > 0 ? '+' : ''}${(e.variacionSemanal! * 100).round()} %'}</td>
  <td class="n">${formatearPrecio(e.ultimo.precio)}<span class="unidad"> ${formatearDia(e.ultimo.fecha)}</span></td>
</tr>''').join();
  return '''
<h2>Tabla de precios</h2>
<table class="datos">
<thead><tr><th>Producto</th><th>Unidad</th><th class="n">Reportes</th><th class="n">Más bajo</th>
<th class="n">Más alto</th><th class="n">Precio típico</th><th class="n">Semana</th><th class="n">Último</th></tr></thead>
<tbody>$filas</tbody></table>''';
}

String _ultimos(DatosParaImprimir datos) {
  if (datos.ultimos.isEmpty) return '';
  final filas = datos.ultimos.map((r) => '''
<tr>
  <td>${_escapar(formatearCuando(r.fecha, datos.ahora))}</td>
  <td>${_escapar(r.producto.nombre)}</td>
  <td>${_escapar(r.mercado.nombre)}</td>
  <td>${_escapar(r.unidad.singular)}</td>
  <td class="n">${formatearPrecio(r.precio)}</td>
  <td>${_escapar(r.reportadoPor)}</td>
</tr>''').join();
  return '''
<h2>Últimos precios reportados</h2>
<table class="datos">
<thead><tr><th>Cuándo</th><th>Producto</th><th>Mercado</th><th>Unidad</th><th class="n">Precio</th><th>Reportó</th></tr></thead>
<tbody>$filas</tbody></table>''';
}

// --------------------------------------------------------------------------- piezas

/// Una barra con su nombre a la izquierda y su valor a la derecha. En papel una barra se entiende
/// de un vistazo y no necesita color.
String _barra(String nombre, String valor, double proporcion) {
  final ancho = (proporcion.clamp(0.02, 1.0) * 100).toStringAsFixed(1);
  return '<div class="barra"><span class="nombre">${_escapar(nombre)}</span>'
      '<span class="riel"><span class="relleno" style="width: $ancho%"></span></span>'
      '<span class="cifra">${_escapar(valor)}</span></div>';
}

String _escapar(String texto) => texto
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

const _estilos = '''
  @page { size: letter; margin: 1.6cm 1.4cm; }
  * { box-sizing: border-box; }
  body { font-family: Calibri, Carlito, Arial, sans-serif; color: #1f1f1f; margin: 0; font-size: 11pt; }
  header { display: flex; justify-content: space-between; align-items: flex-end; gap: 16px;
           border-bottom: 2.5pt solid #2E7D1F; padding-bottom: 8px; margin-bottom: 14px; }
  h1 { font-size: 20pt; margin: 0; color: #1B5E20; }
  h2 { font-size: 13pt; margin: 0 0 2px; color: #1B5E20; }
  .marca { margin: 2px 0 0; color: #6b6b6b; font-size: 9.5pt; }
  .cuando { text-align: right; color: #6b6b6b; font-size: 9.5pt; }
  .cuando p { margin: 0; }
  section { margin-bottom: 18px; page-break-inside: avoid; }
  .pie { margin: 0 0 8px; color: #6b6b6b; font-size: 9.5pt; }
  .remate { margin: 6px 0 0; font-weight: bold; color: #1B5E20; font-size: 10pt; }
  .tarjetas { display: flex; gap: 10px; }
  .tarjeta { flex: 1; border: 1pt solid #d9d9d9; border-radius: 6px; padding: 8px 10px; }
  .rotulo { margin: 0; font-size: 7.5pt; letter-spacing: .4pt; color: #6b6b6b; }
  .valor { margin: 2px 0; font-size: 15pt; font-weight: bold; color: #1B5E20; }
  .nota { margin: 0; font-size: 8.5pt; color: #6b6b6b; }
  .barras { display: flex; flex-direction: column; gap: 3px; }
  .barra { display: flex; align-items: center; gap: 8px; font-size: 10pt; }
  .nombre { width: 34%; }
  .riel { flex: 1; height: 11px; background: #efede8; border-radius: 6px; overflow: hidden; }
  .relleno { display: block; height: 100%; background: #2E7D1F; }
  .cifra { width: 23%; text-align: right; font-variant-numeric: tabular-nums; }
  table { width: 100%; border-collapse: collapse; font-size: 9.5pt; }
  th, td { padding: 4px 6px; border-bottom: .75pt solid #e3e0d8; text-align: left; vertical-align: top; }
  thead th { border-bottom: 1.5pt solid #2E7D1F; font-size: 9pt; }
  thead { display: table-header-group; }
  tr { page-break-inside: avoid; }
  .n { text-align: right; font-variant-numeric: tabular-nums; }
  .unidad { color: #6b6b6b; font-size: 8pt; }
  .barato { color: #1B5E20; }
  .caro { color: #b4540a; }
  .calor td { text-align: right; }
  .calor .barato { background: #e8f3e3; font-weight: bold; }
  .calor .caro { background: #fdeadd; font-weight: bold; }
  .calor .fila { text-align: left; font-weight: normal; }
  .calor .vacia { color: #b0b0b0; text-align: center; }
  footer { margin-top: 18px; border-top: .75pt solid #d9d9d9; padding-top: 6px;
           color: #6b6b6b; font-size: 8.5pt; text-align: center; }
''';
