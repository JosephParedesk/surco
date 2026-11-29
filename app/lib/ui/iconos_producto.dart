import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../domain/model/producto.dart';
import '../domain/model/texto.dart';
import 'iconos_generados.dart';
import 'imagen_nitida.dart';
import 'tema.dart';

/// Figura y color con que se dibuja cada producto en la app y en el tablero.
///
/// En la base de datos cada producto guarda un **emoji** (HU-14): es lo que el servidor sugiere y lo
/// que el productor escoge. Aquí ese emoji se traduce a un icono de contorno y a un color, que es lo
/// que se ve en pantalla: los emojis se ven distintos en cada teléfono y rompen la estética sobria
/// del resto de la interfaz.
///
/// Los productos más comunes tienen su **propio dibujo** en `assets/iconos/`, hecho a la medida del
/// proyecto (ver `tools/recortar_iconos.py`). Para los demás —y para los que agregue la comunidad—
/// se usa una figura de línea de la librería, escogida por el emoji o por la categoría.
class IconoProducto extends StatelessWidget {
  const IconoProducto({super.key, required this.producto, this.tamano = 24});
  final Producto producto;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final dibujo = imagenDe(producto.nombre);
    if (dibujo != null) {
      return ImagenNitida(dibujo, lado: tamano);
    }
    final (icono, color) = figuraDe(producto);
    return Icon(icono, size: tamano, color: color);
  }

  /// La figura de un producto: la de su emoji, o la de su categoría si el emoji no está en la tabla.
  static (IconData, Color) figuraDe(Producto producto) =>
      _porEmoji[producto.emoji] ?? _porCategoria[producto.categoria.nombre] ?? _generico;
}

/// Ruta del dibujo propio de un producto, o `null` si no tiene.
///
/// Se busca por el nombre normalizado (sin tildes, en minúscula y en singular), así que "Papas",
/// "papa" y "PAPA" encuentran el mismo archivo. Para agregar un dibujo nuevo basta con dejar el
/// archivo en `assets/iconos/` y volver a correr `tools/recortar_iconos.py`.
String? imagenDe(String nombreDelProducto) {
  final nombre = normalizar(nombreDelProducto);
  return iconosDisponibles.contains(nombre) ? 'assets/iconos/${nombre.replaceAll(' ', '-')}.png' : null;
}

/// La figura de una categoría, para los filtros.
(IconData, Color) figuraDeCategoria(Categoria categoria) =>
    _porEmoji[categoria.emoji] ?? _porCategoria[categoria.nombre] ?? _generico;

/// La figura de un emoji suelto: se usa al agregar un producto, cuando todavía no existe (HU-14).
(IconData, Color) figuraDeEmoji(String emoji, {Categoria? categoria}) =>
    _porEmoji[emoji] ?? (categoria == null ? _generico : figuraDeCategoria(categoria));

/// La figura de una unidad de venta: en qué se vende el producto.
(IconData, Color) figuraDeUnidad(Unidad unidad) => switch (unidad.singular) {
      'canastilla' => (PhosphorIconsRegular.basket, Colores.apagado),
      'bulto' => (PhosphorIconsRegular.package, Colores.apagado),
      _ => (PhosphorIconsRegular.scales, Colores.apagado),
    };

/// Figura de "todas las categorías".
const figuraDeTodas = (PhosphorIconsRegular.basket, Colores.apagado);

const _generico = (PhosphorIconsRegular.plant, Colores.verde);

const _porCategoria = <String, (IconData, Color)>{
  'Tubérculos': (PhosphorIconsRegular.carrot, Color(0xFFA1743B)),
  'Frutas': (PhosphorIconsRegular.orange, Color(0xFFF57C00)),
  'Hortalizas': (PhosphorIconsRegular.leaf, Color(0xFF4CAF50)),
  'Café y granos': (PhosphorIconsRegular.grains, Color(0xFF6F4E37)),
  'Flores': (PhosphorIconsRegular.flower, Color(0xFFEC87B5)),
};

/// Emoji guardado en la base → figura de contorno y color del producto.
const _porEmoji = <String, (IconData, Color)>{
  // Tubérculos y raíces
  '🥔': (PhosphorIconsRegular.carrot, Color(0xFFA1743B)),
  '🍠': (PhosphorIconsRegular.carrot, Color(0xFFC98A5E)),
  '🥕': (PhosphorIconsRegular.carrot, Color(0xFFE8731A)),
  '🧅': (PhosphorIconsRegular.drop, Color(0xFFB06AA0)),
  '🧄': (PhosphorIconsRegular.drop, Color(0xFFBDA88F)),
  // Granos y café
  '☕': (PhosphorIconsRegular.coffeeBean, Color(0xFF6F4E37)),
  '🌽': (PhosphorIconsRegular.grains, Color(0xFFE3B23C)),
  '🌾': (PhosphorIconsRegular.grains, Color(0xFFC9A227)),
  '🫘': (PhosphorIconsRegular.circle, Color(0xFF8C3A2B)),
  '🫛': (PhosphorIconsRegular.circle, Color(0xFF7CB342)),
  '🥜': (PhosphorIconsRegular.nut, Color(0xFFB07D4A)),
  '🍫': (PhosphorIconsRegular.cookie, Color(0xFF5D4037)),
  // Hortalizas y hierbas
  '🥬': (PhosphorIconsRegular.leaf, Color(0xFF4CAF50)),
  '🥦': (PhosphorIconsRegular.plant, Color(0xFF3B8C3F)),
  '🌿': (PhosphorIconsRegular.leaf, Color(0xFF66BB6A)),
  '🫑': (PhosphorIconsRegular.pepper, Color(0xFF43A047)),
  '🌶️': (PhosphorIconsRegular.pepper, Color(0xFFD32F2F)),
  '🥒': (PhosphorIconsRegular.pepper, Color(0xFF7CB342)),
  '🍆': (PhosphorIconsRegular.pepper, Color(0xFF7E57C2)),
  '🍅': (PhosphorIconsRegular.orange, Color(0xFFD64A3B)),
  '🎃': (PhosphorIconsRegular.orange, Color(0xFFEF6C00)),
  '🍄': (PhosphorIconsRegular.umbrella, Color(0xFFA1554B)),
  '🎋': (PhosphorIconsRegular.plant, Color(0xFF8BC34A)),
  // Frutas
  '🥑': (PhosphorIconsRegular.avocado, Color(0xFF558B2F)),
  '🍌': (PhosphorIconsRegular.moon, Color(0xFFF2C14E)),
  '🍓': (PhosphorIconsRegular.cherries, Color(0xFFE53935)),
  '🫐': (PhosphorIconsRegular.cherries, Color(0xFF5C6BC0)),
  '🍇': (PhosphorIconsRegular.cherries, Color(0xFF7B1FA2)),
  '🍊': (PhosphorIconsRegular.orange, Color(0xFFF57C00)),
  '🍋': (PhosphorIconsRegular.orange, Color(0xFFFBC02D)),
  '🍎': (PhosphorIconsRegular.orange, Color(0xFFE53935)),
  '🍐': (PhosphorIconsRegular.orange, Color(0xFF8BC34A)),
  '🥭': (PhosphorIconsRegular.orange, Color(0xFFF4A52B)),
  '🍍': (PhosphorIconsRegular.cactus, Color(0xFFD9A62E)),
  '🍉': (PhosphorIconsRegular.orange, Color(0xFF43A047)),
  '🍈': (PhosphorIconsRegular.orange, Color(0xFFE8A33D)),
  '🥥': (PhosphorIconsRegular.orange, Color(0xFF795548)),
  '🥝': (PhosphorIconsRegular.orange, Color(0xFF7CB342)),
  // Flores
  '🌸': (PhosphorIconsRegular.flower, Color(0xFFEC87B5)),
  '💐': (PhosphorIconsRegular.flowerLotus, Color(0xFFC2569C)),
  '🌹': (PhosphorIconsRegular.flower, Color(0xFFD32F2F)),
  '🌻': (PhosphorIconsRegular.sun, Color(0xFFF9A825)),
  '🌷': (PhosphorIconsRegular.flowerTulip, Color(0xFFE05A8C)),
  // De la finca
  '🥚': (PhosphorIconsRegular.egg, Color(0xFFC19A6B)),
  '🧀': (PhosphorIconsRegular.cheese, Color(0xFFF2B807)),
  '🥛': (PhosphorIconsRegular.cow, Color(0xFF78909C)),
  '🐔': (PhosphorIconsRegular.bird, Color(0xFFA1887F)),
  '🐟': (PhosphorIconsRegular.fish, Color(0xFF4FA3C7)),
  '🍯': (PhosphorIconsRegular.drop, Color(0xFFD98E04)),
  '🧺': figuraDeTodas,
};
