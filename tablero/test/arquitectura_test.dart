import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Verifica la regla de dependencia de la arquitectura limpia, igual que ArchUnit en el backend:
/// las dependencias siempre apuntan hacia el dominio, nunca al contrario.
void main() {
  Iterable<(String archivo, String import)> importsDe(String carpeta) => Directory(carpeta)
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .expand((f) => f
          .readAsLinesSync()
          .where((l) => l.startsWith('import '))
          .map((l) => (f.path.replaceAll(r'\', '/'), l)));

  void noDebeImportar(Iterable<(String, String)> imports, List<String> prohibidos) {
    for (final (archivo, linea) in imports) {
      for (final prohibido in prohibidos) {
        expect(linea.contains(prohibido), isFalse, reason: '$archivo no debería importar $prohibido:\n  $linea');
      }
    }
  }

  test('el dominio es Dart puro: no conoce Flutter, HTTP, datos, estado ni pantallas', () {
    noDebeImportar(importsDe('lib/domain'),
        ['package:flutter/', 'package:http/', 'data/', 'estado/', 'ui/', 'presentation/']);
  });

  test('la capa de datos no depende del estado ni de la interfaz', () {
    noDebeImportar(importsDe('lib/data'), ['estado/', 'ui/', 'presentation/']);
  });

  test('el estado no habla con la capa de datos: solo con el dominio', () {
    noDebeImportar(importsDe('lib/estado'), ['data/api/', 'data/mapper/']);
  });

  test('los estilos y widgets comunes no dependen de la capa de datos', () {
    noDebeImportar(importsDe('lib/ui'), ['data/api/', 'data/mapper/']);
  });

  test('las pantallas no hablan con la capa de datos: solo dependencias.dart la conoce', () {
    // Quien arma las capas (dependencias.dart) sí conoce la API, y las pruebas falsas también.
    // Cualquier otro archivo que llame a la API se estaría saltando el caso de uso.
    final pantallas = importsDe('lib').where((par) =>
        !par.$1.contains('lib/data/') &&
        !par.$1.contains('lib/pruebas/') &&
        !par.$1.endsWith('/dependencias.dart'));
    noDebeImportar(pantallas, ['data/api/', 'data/mapper/', 'package:http/']);
  });
}
