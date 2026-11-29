// Normalización y sugerencia de emoji, con las mismas reglas que el servidor (HU-14).
// Están en el dominio porque son reglas del negocio, no de la pantalla.

const _tildes = {
  'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u', 'ü': 'u',
  'à': 'a', 'è': 'e', 'ì': 'i', 'ò': 'o', 'ù': 'u', 'ñ': 'n',
};

/// Deja el nombre comparable: sin tildes, en minúscula, sin espacios de sobra y en singular.
/// La "ñ" se convierte en "n", así que "piña" y "pina" son el mismo producto.
String normalizar(String texto) {
  var limpio = texto.trim().toLowerCase();
  _tildes.forEach((con, sin) => limpio = limpio.replaceAll(con, sin));
  limpio = limpio.replaceAll(RegExp('[^a-z0-9 ]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  if (limpio.isEmpty) return '';
  final palabras = limpio.split(' ');
  var ultima = palabras.last;
  if (ultima.length > 4 && ultima.endsWith('es')) {
    ultima = ultima.substring(0, ultima.length - 2);
  } else if (ultima.length > 3 && ultima.endsWith('s')) {
    ultima = ultima.substring(0, ultima.length - 1);
  }
  palabras[palabras.length - 1] = ultima;
  return palabras.join(' ');
}

/// Emoji propuesto para un producto nuevo: coincidencia exacta, palabra conocida dentro del nombre,
/// parecido tolerando errores de escritura y, si nada coincide, el emoji de la categoría.
String sugerirEmoji(String nombre, Map<String, String> palabras, String emojiCategoria) {
  final normalizado = normalizar(nombre);
  if (normalizado.isEmpty || palabras.isEmpty) return emojiCategoria;

  final exacto = palabras[normalizado];
  if (exacto != null) return exacto;

  String? mejor;
  var largoMejor = 0;
  for (final palabra in normalizado.split(' ')) {
    final emoji = palabras[palabra];
    if (emoji != null && palabra.length > largoMejor) {
      mejor = emoji;
      largoMejor = palabra.length;
    }
  }
  if (mejor != null) return mejor;

  for (final palabra in normalizado.split(' ')) {
    final tolerancia = palabra.length >= 6 ? 2 : (palabra.length >= 4 ? 1 : 0);
    if (tolerancia == 0) continue;
    for (final conocida in palabras.entries) {
      if ((conocida.key.length - palabra.length).abs() <= tolerancia &&
          _distancia(palabra, conocida.key) <= tolerancia) {
        return conocida.value;
      }
    }
  }
  return emojiCategoria;
}

/// Distancia de edición: cuántos cambios de letra separan dos palabras.
int _distancia(String a, String b) {
  final fila = List<int>.generate(b.length + 1, (j) => j);
  for (var i = 1; i <= a.length; i++) {
    var anterior = fila[0];
    fila[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final temporal = fila[j];
      final costo = a[i - 1] == b[j - 1] ? 0 : 1;
      fila[j] = [fila[j] + 1, fila[j - 1] + 1, anterior + costo].reduce((x, y) => x < y ? x : y);
      anterior = temporal;
    }
  }
  return fila[b.length];
}
