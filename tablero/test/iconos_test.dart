import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tablero/main_demo.dart';
import 'package:tablero/ui/iconos_generados.dart';
import 'package:tablero/ui/iconos_producto.dart';

/// Los productos más comunes tienen su propio dibujo en assets/iconos/. Si un archivo se pierde o
/// el nombre deja de coincidir, el producto se dibuja con la figura genérica de su categoría y
/// nadie se entera: por eso se comprueba aquí.
void main() {
  test('cada icono de la lista tiene su archivo en assets/iconos/', () {
    for (final nombre in iconosDisponibles) {
      final ruta = 'assets/iconos/${nombre.replaceAll(' ', '-')}.png';
      expect(File(ruta).existsSync(), isTrue, reason: 'falta el archivo $ruta');
    }
    expect(iconosDisponibles, hasLength(51));
  });

  test('el nombre se busca normalizado: tildes, mayúsculas y plurales encuentran el dibujo', () {
    expect(imagenDe('Papa'), 'assets/iconos/papa.png');
    expect(imagenDe('PAPAS'), 'assets/iconos/papa.png');
    expect(imagenDe('Piña'), 'assets/iconos/pina.png');
    expect(imagenDe('Brócoli'), 'assets/iconos/brocoli.png');
    expect(imagenDe('Champiñón'), 'assets/iconos/champinon.png');
    expect(imagenDe('Pimentón'), 'assets/iconos/pimenton.png');
    expect(imagenDe('Tomate de árbol'), 'assets/iconos/tomate-de-arbol.png');
  });

  test('un producto que nadie dibujó no rompe nada: se queda sin archivo propio', () {
    expect(imagenDe('Quinua'), isNull);
  });

  test('todos los productos del catálogo de demostración tienen su dibujo', () {
    final sinDibujo = servidorDeDemostracion()
        .productos
        .map((p) => p['nombre'] as String)
        .where((nombre) => imagenDe(nombre) == null)
        .toList();

    expect(sinDibujo, isEmpty, reason: 'estos productos saldrían con la figura genérica: $sinDibujo');
  });
}
