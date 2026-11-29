import 'package:flutter/material.dart';

import 'package:tablero/ui/tema.dart';

/// Los dos botones del inicio: grandes, con relieve y un degradado del propio color.
///
/// Son la puerta de entrada de la aplicación, así que tienen que verse como algo que se puede
/// tocar: el degradado y la sombra del mismo color los levantan del fondo, y al presionarlos se
/// hunden un poco. En alto contraste se quedan planos y con borde, porque ahí lo que importa es
/// que el límite del botón se vea con claridad.
class BotonGrande extends StatefulWidget {
  const BotonGrande({
    super.key,
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  State<BotonGrande> createState() => _BotonGrandeState();
}

class _BotonGrandeState extends State<BotonGrande> {
  bool _presionado = false;

  @override
  Widget build(BuildContext context) {
    final oscuro = Color.lerp(widget.color, Colors.black, 0.22)!;
    return AnimatedScale(
      scale: _presionado ? 0.975 : 1,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: altoContraste
              ? null
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [widget.color, oscuro],
                ),
          color: altoContraste ? widget.color : null,
          border: altoContraste ? Border.all(color: Colores.texto, width: 2.5) : null,
          boxShadow: altoContraste
              ? null
              : [
                  // La sombra es del color del botón, no gris: se siente parte de él.
                  BoxShadow(
                    color: oscuro.withValues(alpha: _presionado ? 0.22 : 0.38),
                    blurRadius: _presionado ? 8 : 18,
                    offset: Offset(0, _presionado ? 2 : 7),
                  ),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: widget.onTap,
            onTapDown: (_) => setState(() => _presionado = true),
            onTapUp: (_) => setState(() => _presionado = false),
            onTapCancel: () => setState(() => _presionado = false),
            splashColor: Colors.white.withValues(alpha: 0.15),
            highlightColor: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  _Icono(icono: widget.icon),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.title,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.2)),
                        if (widget.subtitle != null)
                          Text(widget.subtitle!,
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 14)),
                      ],
                    ),
                  ),
                  // Flecha: dice que el botón lleva a otra parte.
                  Icon(Icons.chevron_right_rounded, color: Colors.white.withValues(alpha: 0.75), size: 26),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// El ícono sobre un cuadro claro, con un aro apenas visible que lo despega del fondo del botón.
class _Icono extends StatelessWidget {
  const _Icono({required this.icono});
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: altoContraste ? 0.25 : 0.18),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28), width: 1.2),
      ),
      child: Icon(icono, color: Colors.white, size: 26),
    );
  }
}
