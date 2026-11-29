import 'dart:typed_data';

/// Versión sin navegador (ver [descargas.dart]).
///
/// Las pruebas corren en la máquina virtual de Dart, donde no existe `dart:js_interop`. Aquí no
/// hay nada que descargar ni que imprimir, así que los métodos no hacen nada.
class Descargas {
  const Descargas._();

  static void archivo(String nombreArchivo, Uint8List contenido, String tipo) {}

  static void imprimirHtml(String html) {}
}
