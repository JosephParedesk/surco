import 'package:flutter_test/flutter_test.dart';
import 'package:tablero/domain/model/texto.dart';

/// Las mismas reglas que aplica el servidor (HU-14).
void main() {
  group('normalizar', () {
    test('quita tildes, mayúsculas, espacios y plural', () {
      expect(normalizar('Papa'), 'papa');
      expect(normalizar('PAPAS'), 'papa');
      expect(normalizar('  Tomate de Árbol '), 'tomate de arbol');
      expect(normalizar('Flores'), 'flor');
      expect(normalizar('Piña'), 'pina');
      expect(normalizar('arroz'), 'arroz');
    });
  });

  group('sugerirEmoji', () {
    const palabras = {'papa': '🥔', 'mazorca': '🌽', 'tomate': '🍅', 'mora': '🫐'};

    test('coincidencia exacta y plural', () {
      expect(sugerirEmoji('Papa', palabras, '🥬'), '🥔');
      expect(sugerirEmoji('papas', palabras, '🥬'), '🥔');
    });

    test('palabra conocida dentro del nombre, prefiriendo la más larga', () {
      expect(sugerirEmoji('Papa criolla', palabras, '🥬'), '🥔');
      expect(sugerirEmoji('Tomate de árbol', palabras, '🥬'), '🍅');
    });

    test('tolera errores de escritura', () {
      expect(sugerirEmoji('mazorka', palabras, '🥬'), '🌽');
    });

    test('si no conoce la palabra usa el emoji de la categoría', () {
      expect(sugerirEmoji('quinua', palabras, '🥬'), '🥬');
      expect(sugerirEmoji('lo que sea', const {}, '🌱'), '🌱');
    });
  });
}
