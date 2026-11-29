/// Descargar e imprimir lo que muestra el tablero. Para Asocítricos o la alcaldía, poder bajarse
/// la tabla a Excel vale más que otra gráfica.
///
/// Son las dos únicas cosas del proyecto que dependen del navegador. La implementación real usa
/// `dart:js_interop`, que no existe cuando las pruebas corren en la máquina virtual de Dart; por
/// eso se escoge una u otra al compilar.
library;

export 'descargas_vm.dart' if (dart.library.js_interop) 'descargas_web.dart';
export 'exportacion.dart';
export 'impresion.dart';
export 'libro_excel.dart';
