import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Descargas de verdad, con las funciones del navegador (ver [descargas.dart]).
class Descargas {
  const Descargas._();

  /// Baja un archivo al computador de quien está mirando el tablero.
  static void archivo(String nombreArchivo, Uint8List contenido, String tipo) {
    final partes = [contenido.toJS].toJS;
    final blob = web.Blob(partes, web.BlobPropertyBag(type: tipo));
    final url = web.URL.createObjectURL(blob);
    final enlace = web.document.createElement('a') as web.HTMLAnchorElement
      ..href = url
      ..download = nombreArchivo;
    enlace.click();
    web.URL.revokeObjectURL(url);
  }

  /// Manda a la impresora un documento propio, no la pantalla.
  ///
  /// El HTML se carga en un marco escondido y se imprime desde ahí: así la hoja sale con el
  /// formato pensado para el papel y no con lo que cabía en la ventana del navegador. El marco se
  /// quita al rato, cuando el navegador ya mostró su diálogo.
  static void imprimirHtml(String html) {
    final marco = web.document.createElement('iframe') as web.HTMLIFrameElement
      ..style.position = 'fixed'
      ..style.right = '0'
      ..style.bottom = '0'
      ..style.width = '0'
      ..style.height = '0'
      ..style.border = '0'
      ..srcdoc = html.toJS;
    marco.onload = ((web.Event _) {
      marco.contentWindow?.focus();
      marco.contentWindow?.print();
    }).toJS;
    web.document.body!.appendChild(marco);
  }
}
