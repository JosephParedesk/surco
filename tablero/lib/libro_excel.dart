/// Arma un libro de Excel (.xlsx) de verdad, sin ninguna librería de por medio.
///
/// Antes se bajaba un CSV. Un CSV es texto plano: no guarda colores, ni títulos, ni el logo, y
/// Excel ni siquiera parte las columnas igual en todos los computadores —depende de si el Windows
/// está configurado con coma o con punto y coma—, así que a mucha gente le quedaba todo apelotonado
/// en la primera columna. Un .xlsx no tiene esa ambigüedad y además se puede presentar bonito.
///
/// Un .xlsx es un ZIP con varios archivos XML adentro. Aquí se escriben a mano los que hacen falta:
/// el libro, las hojas, los estilos y —si se pasa logo— el dibujo con la imagen. Se guardan sin
/// comprimir (método "store"), que es un ZIP perfectamente válido y evita tener que implementar
/// deflate.
library;

import 'dart:convert';
import 'dart:typed_data';

/// Cómo se muestra el valor de una celda en Excel.
enum Formato { texto, numero, dinero, fecha, fechaHora, porcentaje, apagado }

/// Una celda del cuerpo de la tabla.
class Celda {
  const Celda(this.valor, this.formato);

  const Celda.texto(String? texto) : this(texto, Formato.texto);

  /// Texto secundario, en gris: "mediana", "promedio"...
  const Celda.apagado(String? texto) : this(texto, Formato.apagado);

  const Celda.numero(num? valor) : this(valor, Formato.numero);

  /// Pesos: se guarda el número pelado y Excel le pone el "$" y los puntos de mil. Guardarlo como
  /// número es lo que deja sumarlo y ordenarlo en la hoja.
  const Celda.dinero(num? valor) : this(valor, Formato.dinero);

  const Celda.fecha(DateTime? cuando) : this(cuando, Formato.fecha);

  const Celda.fechaHora(DateTime? cuando) : this(cuando, Formato.fechaHora);

  /// Proporción: 0.05 se ve como "+5 %".
  const Celda.porcentaje(double? valor) : this(valor, Formato.porcentaje);

  static const vacia = Celda(null, Formato.texto);

  final Object? valor;
  final Formato formato;
}

/// Una pestaña del libro, con su franja de color y sus filas.
class Hoja {
  const Hoja({
    required this.nombre,
    required this.titulo,
    required this.subtitulo,
    required this.encabezados,
    required this.filas,
  });

  /// Lo que se lee en la pestaña de abajo. Excel no acepta más de 31 caracteres.
  final String nombre;

  /// El título grande de la franja verde: "Precios de tomate en la Plaza de Mercado...".
  final String titulo;

  /// La línea chiquita de abajo: los filtros y cuándo se descargó.
  final String subtitulo;

  final List<String> encabezados;
  final List<List<Celda>> filas;
}

/// El libro completo, listo para descargar.
///
/// [logo]: PNG que va en la esquina de la primera hoja; si es null no se dibuja nada
Uint8List armarXlsx(List<Hoja> hojas, {Uint8List? logo}) {
  assert(hojas.isNotEmpty, 'un libro sin hojas no lo abre Excel');
  final archivos = <String, Uint8List>{
    '[Content_Types].xml': _bytes(_contentTypes(hojas.length, conLogo: logo != null)),
    '_rels/.rels': _bytes(_relsRaiz),
    'xl/workbook.xml': _bytes(_workbook(hojas)),
    'xl/_rels/workbook.xml.rels': _bytes(_relsLibro(hojas.length)),
    'xl/styles.xml': _bytes(_estilos),
    for (var i = 0; i < hojas.length; i++)
      'xl/worksheets/sheet${i + 1}.xml': _bytes(_hoja(hojas[i], conLogo: logo != null)),
    if (logo != null) ...{
      // Todas las hojas enseñan el mismo logo, pero cada una necesita su propio dibujo; la
      // imagen en sí se guarda una sola vez.
      for (var i = 1; i <= hojas.length; i++) ...{
        'xl/worksheets/_rels/sheet$i.xml.rels': _bytes(_relsHoja(i)),
        'xl/drawings/drawing$i.xml': _bytes(_dibujo),
        'xl/drawings/_rels/drawing$i.xml.rels': _bytes(_relsDibujo),
      },
      'xl/media/logo.png': logo,
    },
  };
  return _zip(archivos);
}

Uint8List _bytes(String xml) => Uint8List.fromList(utf8.encode(xml));

// --- Las partes XML del libro --------------------------------------------------------------

const _nsHoja = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
const _nsRel = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
const _nsPaquete = 'http://schemas.openxmlformats.org/package/2006/relationships';
const _cabeceraXml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
const _tipoOffice = 'application/vnd.openxmlformats-officedocument';

String _contentTypes(int hojas, {required bool conLogo}) => '$_cabeceraXml'
    '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
    '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
    '<Default Extension="xml" ContentType="application/xml"/>'
    '${conLogo ? '<Default Extension="png" ContentType="image/png"/>' : ''}'
    '<Override PartName="/xl/workbook.xml" ContentType="$_tipoOffice.spreadsheetml.sheet.main+xml"/>'
    '<Override PartName="/xl/styles.xml" ContentType="$_tipoOffice.spreadsheetml.styles+xml"/>'
    '${[
      for (var i = 1; i <= hojas; i++)
        '<Override PartName="/xl/worksheets/sheet$i.xml" ContentType="$_tipoOffice.spreadsheetml.worksheet+xml"/>'
    ].join()}'
    '${!conLogo ? '' : [
      for (var i = 1; i <= hojas; i++)
        '<Override PartName="/xl/drawings/drawing$i.xml" ContentType="$_tipoOffice.drawing+xml"/>'
    ].join()}'
    '</Types>';

const _relsRaiz = '$_cabeceraXml'
    '<Relationships xmlns="$_nsPaquete">'
    '<Relationship Id="rId1" Type="$_nsRel/officeDocument" Target="xl/workbook.xml"/>'
    '</Relationships>';

String _workbook(List<Hoja> hojas) => '$_cabeceraXml'
    '<workbook xmlns="$_nsHoja" xmlns:r="$_nsRel"><sheets>'
    '${[
      for (var i = 0; i < hojas.length; i++)
        '<sheet name="${_escapar(_nombreDeHoja(hojas[i].nombre))}" sheetId="${i + 1}" r:id="rId${i + 1}"/>'
    ].join()}'
    '</sheets></workbook>';

/// Excel no acepta ciertos caracteres en el nombre de la pestaña, ni más de 31.
String _nombreDeHoja(String nombre) {
  final limpio = nombre.replaceAll(RegExp(r'[\[\]:*?/\\]'), ' ').trim();
  return limpio.length <= 31 ? limpio : limpio.substring(0, 31);
}

String _relsLibro(int hojas) => '$_cabeceraXml'
    '<Relationships xmlns="$_nsPaquete">'
    '${[
      for (var i = 1; i <= hojas; i++)
        '<Relationship Id="rId$i" Type="$_nsRel/worksheet" Target="worksheets/sheet$i.xml"/>'
    ].join()}'
    '<Relationship Id="rId${hojas + 1}" Type="$_nsRel/styles" Target="styles.xml"/>'
    '</Relationships>';

String _relsHoja(int hoja) => '$_cabeceraXml'
    '<Relationships xmlns="$_nsPaquete">'
    '<Relationship Id="rId1" Type="$_nsRel/drawing" Target="../drawings/drawing$hoja.xml"/>'
    '</Relationships>';

const _relsDibujo = '$_cabeceraXml'
    '<Relationships xmlns="$_nsPaquete">'
    '<Relationship Id="rId1" Type="$_nsRel/image" Target="../media/logo.png"/>'
    '</Relationships>';

/// El logo, anclado en la esquina de la franja verde. Las medidas van en EMU (914.400 por
/// pulgada): 533.400 son 56 píxeles, que es casi lo alto de las dos primeras filas.
const _dibujo = '$_cabeceraXml'
    '<xdr:wsDr xmlns:xdr="http://schemas.openxmlformats.org/drawingml/2006/spreadsheetDrawing"'
    ' xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main">'
    '<xdr:oneCellAnchor>'
    '<xdr:from><xdr:col>0</xdr:col><xdr:colOff>95250</xdr:colOff>'
    '<xdr:row>0</xdr:row><xdr:rowOff>57150</xdr:rowOff></xdr:from>'
    '<xdr:ext cx="533400" cy="533400"/>'
    '<xdr:pic>'
    '<xdr:nvPicPr><xdr:cNvPr id="2" name="Logo Surco"/>'
    '<xdr:cNvPicPr><a:picLocks noChangeAspect="1"/></xdr:cNvPicPr></xdr:nvPicPr>'
    '<xdr:blipFill><a:blip xmlns:r="$_nsRel" r:embed="rId1"/>'
    '<a:stretch><a:fillRect/></a:stretch></xdr:blipFill>'
    '<xdr:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="533400" cy="533400"/></a:xfrm>'
    '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom></xdr:spPr>'
    '</xdr:pic><xdr:clientData/></xdr:oneCellAnchor></xdr:wsDr>';

/// Los colores son los mismos de la aplicación (ver `ui/tema.dart`), para que lo que se baja se
/// vea de la misma familia que el tablero.
const _estilos = '$_cabeceraXml'
    '<styleSheet xmlns="$_nsHoja">'
    '<numFmts count="4">'
    '<numFmt numFmtId="164" formatCode="&quot;\$&quot;#,##0"/>'
    '<numFmt numFmtId="165" formatCode="dd/mm/yyyy"/>'
    '<numFmt numFmtId="166" formatCode="dd/mm/yyyy\\ hh:mm"/>'
    '<numFmt numFmtId="167" formatCode="+0\\ %;-0\\ %;0\\ %"/>'
    '</numFmts>'
    '<fonts count="5">'
    '<font><sz val="11"/><color rgb="FF1F1F1F"/><name val="Calibri"/></font>'
    '<font><b/><sz val="16"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font>'
    '<font><sz val="10"/><color rgb="FFD7E8CF"/><name val="Calibri"/></font>'
    '<font><b/><sz val="11"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font>'
    '<font><sz val="10"/><color rgb="FF6B6B6B"/><name val="Calibri"/></font>'
    '</fonts>'
    '<fills count="4">'
    '<fill><patternFill patternType="none"/></fill>'
    '<fill><patternFill patternType="gray125"/></fill>'
    '<fill><patternFill patternType="solid"><fgColor rgb="FF2E7D1F"/><bgColor indexed="64"/></patternFill></fill>'
    '<fill><patternFill patternType="solid"><fgColor rgb="FF1B5E20"/><bgColor indexed="64"/></patternFill></fill>'
    '</fills>'
    '<borders count="2">'
    '<border><left/><right/><top/><bottom/><diagonal/></border>'
    '<border>'
    '<left style="thin"><color rgb="FFE6E1D6"/></left>'
    '<right style="thin"><color rgb="FFE6E1D6"/></right>'
    '<top style="thin"><color rgb="FFE6E1D6"/></top>'
    '<bottom style="thin"><color rgb="FFE6E1D6"/></bottom>'
    '<diagonal/></border>'
    '</borders>'
    '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
    '<cellXfs count="11">'
    // 0: lo que no lleva formato.
    '<xf xfId="0" numFmtId="0" fontId="0" fillId="0" borderId="0"/>'
    // 1: el título de la franja verde.
    '<xf xfId="0" numFmtId="0" fontId="1" fillId="2" borderId="0" applyFont="1" applyFill="1"'
    ' applyAlignment="1"><alignment vertical="center"/></xf>'
    // 2: la línea de filtros, debajo del título.
    '<xf xfId="0" numFmtId="0" fontId="2" fillId="2" borderId="0" applyFont="1" applyFill="1"'
    ' applyAlignment="1"><alignment vertical="center"/></xf>'
    // 3: el encabezado de cada columna.
    '<xf xfId="0" numFmtId="0" fontId="3" fillId="3" borderId="1" applyFont="1" applyFill="1"'
    ' applyBorder="1" applyAlignment="1">'
    '<alignment horizontal="center" vertical="center" wrapText="1"/></xf>'
    // 4: texto.
    '<xf xfId="0" numFmtId="0" fontId="0" fillId="0" borderId="1" applyBorder="1"'
    ' applyAlignment="1"><alignment vertical="center"/></xf>'
    // 5: número.
    '<xf xfId="0" numFmtId="0" fontId="0" fillId="0" borderId="1" applyBorder="1"'
    ' applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>'
    // 6: pesos.
    '<xf xfId="0" numFmtId="164" fontId="0" fillId="0" borderId="1" applyNumberFormat="1"'
    ' applyBorder="1" applyAlignment="1"><alignment horizontal="right" vertical="center"/></xf>'
    // 7: fecha.
    '<xf xfId="0" numFmtId="165" fontId="0" fillId="0" borderId="1" applyNumberFormat="1"'
    ' applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>'
    // 8: fecha con hora.
    '<xf xfId="0" numFmtId="166" fontId="0" fillId="0" borderId="1" applyNumberFormat="1"'
    ' applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>'
    // 9: porcentaje.
    '<xf xfId="0" numFmtId="167" fontId="0" fillId="0" borderId="1" applyNumberFormat="1"'
    ' applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>'
    // 10: texto secundario, en gris.
    '<xf xfId="0" numFmtId="0" fontId="4" fillId="0" borderId="1" applyFont="1" applyBorder="1"'
    ' applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>'
    '</cellXfs>'
    '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>'
    '</styleSheet>';

/// En qué fila va el encabezado de la tabla: franja verde (1 y 2) y un renglón de aire (3).
const _filaEncabezado = 4;

int _estiloDe(Formato formato) => switch (formato) {
      Formato.texto => 4,
      Formato.numero => 5,
      Formato.dinero => 6,
      Formato.fecha => 7,
      Formato.fechaHora => 8,
      Formato.porcentaje => 9,
      Formato.apagado => 10,
    };

String _hoja(Hoja hoja, {required bool conLogo}) {
  final columnas = hoja.encabezados.length;
  final ultima = _letraColumna(columnas);
  final ultimaFila = _filaEncabezado + hoja.filas.length;

  final cuerpo = StringBuffer()
    ..write(_franja(hoja.titulo, fila: 1, estilo: 1, columnas: columnas))
    ..write(_franja(hoja.subtitulo, fila: 2, estilo: 2, columnas: columnas))
    ..write('<row r="3" ht="7" customHeight="1"/>')
    ..write('<row r="$_filaEncabezado" ht="30" customHeight="1">')
    ..writeAll([
      for (var c = 0; c < columnas; c++)
        '<c r="${_letraColumna(c + 1)}$_filaEncabezado" t="inlineStr" s="3">'
            '<is><t xml:space="preserve">${_escapar(hoja.encabezados[c])}</t></is></c>'
    ])
    ..write('</row>');

  for (var f = 0; f < hoja.filas.length; f++) {
    final fila = hoja.filas[f];
    final numero = _filaEncabezado + 1 + f;
    cuerpo.write('<row r="$numero">');
    for (var c = 0; c < columnas; c++) {
      cuerpo.write(_celda(_letraColumna(c + 1), numero, c < fila.length ? fila[c] : Celda.vacia));
    }
    cuerpo.write('</row>');
  }

  // El orden de estas etiquetas no es libre: así lo exige el esquema de Excel.
  return '$_cabeceraXml'
      '<worksheet xmlns="$_nsHoja" xmlns:r="$_nsRel">'
      '<sheetPr><pageSetUpPr fitToPage="1"/></sheetPr>'
      '<dimension ref="A1:$ultima$ultimaFila"/>'
      '<sheetViews><sheetView showGridLines="0" workbookViewId="0">'
      // El encabezado se queda pegado arriba aunque la tabla tenga mil filas.
      '<pane ySplit="$_filaEncabezado" topLeftCell="A${_filaEncabezado + 1}"'
      ' activePane="bottomLeft" state="frozen"/>'
      '<selection pane="bottomLeft" activeCell="A${_filaEncabezado + 1}"'
      ' sqref="A${_filaEncabezado + 1}"/>'
      '</sheetView></sheetViews>'
      '<sheetFormatPr defaultRowHeight="16"/>'
      '<cols>${_anchos(hoja)}</cols>'
      '<sheetData>$cuerpo</sheetData>'
      // Las flechitas de filtro en el encabezado, para seguir recortando dentro de Excel.
      '${hoja.filas.isEmpty ? '' : '<autoFilter ref="A$_filaEncabezado:$ultima$ultimaFila"/>'}'
      '<mergeCells count="2">'
      '<mergeCell ref="B1:${ultima}1"/><mergeCell ref="B2:${ultima}2"/>'
      '</mergeCells>'
      '<pageMargins left="0.4" right="0.4" top="0.5" bottom="0.5" header="0.3" footer="0.3"/>'
      '<pageSetup orientation="landscape" fitToWidth="1" fitToHeight="0"/>'
      '${conLogo ? '<drawing r:id="rId1"/>' : ''}'
      '</worksheet>';
}

/// Una de las dos líneas de la franja verde. La celda A queda libre para el logo y el texto va de
/// la B en adelante, combinado hasta la última columna.
String _franja(String texto, {required int fila, required int estilo, required int columnas}) {
  final celdas = StringBuffer('<c r="A$fila" s="$estilo"/>')
    ..write('<c r="B$fila" t="inlineStr" s="$estilo">'
        '<is><t xml:space="preserve">${_escapar(texto)}</t></is></c>');
  // Las demás van vacías pero con el mismo relleno, para que el verde no se corte a la mitad.
  for (var c = 3; c <= columnas; c++) {
    celdas.write('<c r="${_letraColumna(c)}$fila" s="$estilo"/>');
  }
  return '<row r="$fila" ht="${fila == 1 ? 32 : 20}" customHeight="1">$celdas</row>';
}

String _celda(String columna, int fila, Celda celda) {
  final valor = celda.valor;
  final estilo = _estiloDe(celda.formato);
  if (valor == null || (valor is String && valor.isEmpty)) {
    return '<c r="$columna$fila" s="$estilo"/>';
  }
  if (valor is DateTime) {
    return '<c r="$columna$fila" s="$estilo"><v>${_serialDeFecha(valor)}</v></c>';
  }
  if (valor is num) return '<c r="$columna$fila" s="$estilo"><v>$valor</v></c>';
  return '<c r="$columna$fila" t="inlineStr" s="$estilo">'
      '<is><t xml:space="preserve">${_escapar('$valor')}</t></is></c>';
}

/// Excel cuenta los días desde el 30 de diciembre de 1899; la hora es la fracción del día.
String _serialDeFecha(DateTime cuando) {
  final dias =
      DateTime(cuando.year, cuando.month, cuando.day).difference(DateTime(1899, 12, 30)).inDays;
  final segundos = cuando.hour * 3600 + cuando.minute * 60 + cuando.second;
  return segundos == 0 ? '$dias' : (dias + segundos / 86400).toStringAsFixed(10);
}

/// El ancho de cada columna sale de su contenido más largo, para no tener que ajustarlas a mano.
String _anchos(Hoja hoja) {
  final anchos = [for (final encabezado in hoja.encabezados) encabezado.length.clamp(0, 18)];
  for (final fila in hoja.filas) {
    for (var c = 0; c < anchos.length && c < fila.length; c++) {
      final valor = fila[c].valor;
      final largo = switch (valor) {
        null => 0,
        DateTime() => fila[c].formato == Formato.fechaHora ? 16 : 10,
        num() => '$valor'.length + 2,
        _ => '$valor'.length,
      };
      if (largo > anchos[c]) anchos[c] = largo;
    }
  }
  return [
    for (var c = 0; c < anchos.length; c++)
      '<col min="${c + 1}" max="${c + 1}" width="${(anchos[c] + 4).clamp(11, 40)}" customWidth="1"/>'
  ].join();
}

/// 1 -> A, 27 -> AA.
String _letraColumna(int numero) {
  var n = numero;
  final alReves = <int>[];
  while (n > 0) {
    alReves.add(65 + (n - 1) % 26);
    n = (n - 1) ~/ 26;
  }
  return String.fromCharCodes(alReves.reversed);
}

String _escapar(String texto) => texto
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

// --- El ZIP ---------------------------------------------------------------------------------

/// Empaqueta los archivos en un ZIP sin comprimir.
///
/// Comprimir ahorraría espacio, pero obligaría a implementar deflate; un libro de precios pesa
/// unas pocas decenas de kilobytes y se baja del servidor que ya está al lado.
Uint8List _zip(Map<String, Uint8List> archivos) {
  final salida = BytesBuilder();
  final directorio = BytesBuilder();
  var cuantos = 0;

  archivos.forEach((nombre, contenido) {
    final nombreBytes = utf8.encode(nombre);
    final crc = _crc32(contenido);
    final desplazamiento = salida.length;

    salida
      ..add(_u32(0x04034b50))
      ..add(_u16(20)) // versión necesaria para abrirlo
      ..add(_u16(0x0800)) // los nombres van en UTF-8
      ..add(_u16(0)) // sin comprimir
      ..add(_u16(0)) // hora
      ..add(_u16(0x21)) // fecha: 1 de enero de 1980, la más vieja que admite el formato
      ..add(_u32(crc))
      ..add(_u32(contenido.length))
      ..add(_u32(contenido.length))
      ..add(_u16(nombreBytes.length))
      ..add(_u16(0)) // sin campos extra
      ..add(nombreBytes)
      ..add(contenido);

    directorio
      ..add(_u32(0x02014b50))
      ..add(_u16(20)) // versión que lo creó
      ..add(_u16(20))
      ..add(_u16(0x0800))
      ..add(_u16(0))
      ..add(_u16(0))
      ..add(_u16(0x21))
      ..add(_u32(crc))
      ..add(_u32(contenido.length))
      ..add(_u32(contenido.length))
      ..add(_u16(nombreBytes.length))
      ..add(_u16(0)) // extra
      ..add(_u16(0)) // comentario
      ..add(_u16(0)) // disco
      ..add(_u16(0)) // atributos internos
      ..add(_u32(0)) // atributos externos
      ..add(_u32(desplazamiento))
      ..add(nombreBytes);
    cuantos++;
  });

  final inicioDirectorio = salida.length;
  final bytesDirectorio = directorio.toBytes();
  salida
    ..add(bytesDirectorio)
    ..add(_u32(0x06054b50))
    ..add(_u16(0))
    ..add(_u16(0))
    ..add(_u16(cuantos))
    ..add(_u16(cuantos))
    ..add(_u32(bytesDirectorio.length))
    ..add(_u32(inicioDirectorio))
    ..add(_u16(0)); // sin comentario
  return salida.toBytes();
}

List<int> _u16(int v) => [v & 0xFF, (v >> 8) & 0xFF];

List<int> _u32(int v) => [v & 0xFF, (v >> 8) & 0xFF, (v >> 16) & 0xFF, (v >> 24) & 0xFF];

final _tablaCrc = List<int>.generate(256, (i) {
  var c = i;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

int _crc32(List<int> datos) {
  var crc = 0xFFFFFFFF;
  for (final byte in datos) {
    crc = _tablaCrc[(crc ^ byte) & 0xFF] ^ (crc >> 8);
  }
  return crc ^ 0xFFFFFFFF;
}
