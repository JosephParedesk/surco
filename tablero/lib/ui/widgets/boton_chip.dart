import 'package:flutter/material.dart';
import '../imagen_nitida.dart';

import '../tema.dart';

class BotonChip extends StatelessWidget {
  const BotonChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.emoji,
    this.icono,
    this.imagen,
  });

  final String label;
  final String? emoji;

  /// Figura de contorno; si se indica, se dibuja en vez del emoji.
  final (IconData, Color)? icono;

  /// Dibujo propio del producto (ruta en assets); manda sobre la figura y sobre el emoji.
  final String? imagen;

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // El color y la sombra cambian con una transición: se nota cuál se acaba de tocar.
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(40),
        boxShadow: selected
            ? [BoxShadow(color: Colores.verde.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 3))]
            : const [BoxShadow(color: Color(0x0D1F1F1F), blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: Material(
        color: selected ? Colores.verde : Colors.white,
        shape: StadiumBorder(side: BorderSide(color: selected ? Colores.verde : Colores.borde, width: 1.5)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (imagen != null) ...[
                  ImagenNitida(imagen!, lado: 20),
                  const SizedBox(width: 8),
                ] else if (icono != null) ...[
                  Icon(icono!.$1, size: 18, color: selected ? Colors.white : icono!.$2),
                  const SizedBox(width: 8),
                ] else if (emoji != null) ...[
                  Text(emoji!, style: const TextStyle(fontSize: 15)),
                  const SizedBox(width: 8),
                ],
                // Flexible: hay nombres de producto largos y el chip tiene que caber en el ancho
                // del celular en vez de desbordarse.
                Flexible(
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 180),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : Colores.texto,
                    ),
                    child: Text(label, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Fila horizontal desplazable de chips.
class FilaChips extends StatelessWidget {
  const FilaChips({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      // Las sombras de los chips se salen un poco del renglón: el padding evita que se corten.
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [for (final c in children) Padding(padding: const EdgeInsets.only(right: 8), child: c)]),
    );
  }
}
