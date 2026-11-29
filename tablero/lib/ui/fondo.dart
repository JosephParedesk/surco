import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'tema.dart';

/// Fondo de la aplicación: un degradado suave, manchas de luz del color de la marca, una trama de
/// puntos que da textura de papel, unas hojas dibujadas a línea y una loma al pie de la pantalla.
///
/// La idea es que el fondo tenga algo que mirar sin robarse la atención: todo va con
/// transparencias bajas y con los verdes y naranjas del proyecto, nunca con colores nuevos. Las
/// hojas van de contorno y no rellenas, igual que los iconos de los productos, para que la
/// aplicación se vea de una sola pieza.
class FondoDeMarca extends StatelessWidget {
  const FondoDeMarca({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFBF9F4), Colores.fondo, Color(0xFFE9F0E2)],
          stops: [0, 0.55, 1],
        ),
      ),
      child: CustomPaint(
        painter: _PintorFondo(),
        // El dibujo va detrás del contenido y no intercepta los toques.
        child: child,
      ),
    );
  }
}

class _PintorFondo extends CustomPainter {
  /// Círculos grandes y difusos, como manchas de luz sobre el papel.
  static const _manchas = [
    (Alignment(-0.9, -0.85), 0.44, Colores.verde, 0.08),
    (Alignment(1.15, -0.45), 0.34, Colores.naranja, 0.055),
    (Alignment(0.15, 1.15), 0.52, Colores.verdeOscuro, 0.06),
    (Alignment(1.0, 0.75), 0.26, Colores.verde, 0.045),
  ];

  /// Hojas sueltas: centro (en proporción de la pantalla), largo, giro y grosor del trazo.
  static const _hojas = [
    (Offset(0.06, 0.70), 0.22, -0.45, 2.2),
    (Offset(0.95, 0.20), 0.17, 2.45, 1.8),
    (Offset(0.74, 0.96), 0.14, 0.85, 1.6),
    (Offset(0.30, 0.06), 0.12, 1.9, 1.4),
  ];

  @override
  void paint(Canvas lienzo, Size tamano) {
    final lado = math.max(tamano.width, tamano.height);

    for (final (donde, proporcion, color, opacidad) in _manchas) {
      lienzo.drawCircle(
        donde.alongSize(tamano),
        lado * proporcion,
        Paint()
          ..color = color.withValues(alpha: opacidad)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, lado * 0.12),
      );
    }

    _trama(lienzo, tamano);
    _loma(lienzo, tamano);

    for (final (centro, escala, giro, grosor) in _hojas) {
      lienzo.save();
      lienzo.translate(centro.dx * tamano.width, centro.dy * tamano.height);
      lienzo.rotate(giro);
      final largo = lado * escala;
      final trazo = Paint()
        ..color = Colores.verdeOscuro.withValues(alpha: 0.10)
        ..style = PaintingStyle.stroke
        ..strokeWidth = grosor
        ..strokeCap = StrokeCap.round;
      lienzo.drawPath(_hoja(largo), trazo);
      // La vena del centro: con ella la hoja se lee como dibujo y no como una gota.
      lienzo.drawLine(Offset.zero, Offset(0, -largo * 0.92), trazo);
      lienzo.restore();
    }
  }

  /// Trama de puntos: textura de papel, sin que se distinga un patrón evidente.
  ///
  /// Las filas van corridas media casilla, como un panal, y el punto se hace más pequeño hacia
  /// abajo para que la pantalla no se sienta igual de cargada de arriba a abajo.
  static void _trama(Canvas lienzo, Size tamano) {
    const paso = 32.0;
    var fila = 0;
    for (var y = paso / 2; y < tamano.height; y += paso) {
      final desfase = fila.isEven ? 0.0 : paso / 2;
      final radio = 1.3 - 0.5 * (y / tamano.height);
      final punto = Paint()
        ..color = Colores.verdeOscuro.withValues(alpha: 0.075 - 0.03 * (y / tamano.height));
      for (var x = paso / 2 + desfase; x < tamano.width; x += paso) {
        lienzo.drawCircle(Offset(x, y), radio, punto);
      }
      fila++;
    }
  }

  /// Dos lomas muy tenues al pie de la pantalla: el horizonte del paisaje, en una sola línea.
  static void _loma(Canvas lienzo, Size tamano) {
    for (final (alto, opacidad, grosor) in [(0.80, 0.09, 2.0), (0.86, 0.06, 1.4)]) {
      final y = tamano.height * alto;
      lienzo.drawPath(
        Path()
          ..moveTo(-10, y)
          ..quadraticBezierTo(tamano.width * 0.3, y - tamano.height * 0.06, tamano.width * 0.62, y)
          ..quadraticBezierTo(tamano.width * 0.85, y + tamano.height * 0.03, tamano.width + 10, y - tamano.height * 0.02),
        Paint()
          ..color = Colores.verde.withValues(alpha: opacidad)
          ..style = PaintingStyle.stroke
          ..strokeWidth = grosor
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  /// Silueta de una hoja: dos curvas que se encuentran en la punta y en el tallo.
  static Path _hoja(double largo) {
    final ancho = largo * 0.45;
    return Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(ancho, -largo * 0.25, 0, -largo)
      ..quadraticBezierTo(-ancho, -largo * 0.25, 0, 0)
      ..close();
  }

  @override
  bool shouldRepaint(_PintorFondo anterior) => false;
}
