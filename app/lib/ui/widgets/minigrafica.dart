import 'package:flutter/material.dart';

import '../tema.dart';

/// Mini gráfica de línea para meter dentro de una fila o una tarjeta: muestra la forma del precio
/// en los últimos días sin ejes, sin números y sin ocupar espacio.
///
/// Se dibuja a mano con un `CustomPainter` en vez de usar una librería de gráficas: así la app y el
/// tablero la comparten sin arrastrar `fl_chart` al núcleo.
class MiniGrafica extends StatelessWidget {
  const MiniGrafica({
    super.key,
    required this.valores,
    this.ancho = 110,
    this.alto = 34,
    this.color = Colores.verde,
  });

  /// Precios en orden, del más viejo al más reciente.
  final List<int> valores;
  final double ancho;
  final double alto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (valores.length < 2) {
      return SizedBox(
        width: ancho,
        height: alto,
        child: const Center(
          child: Text('sin histórico', style: TextStyle(fontSize: 10, color: Colores.apagado)),
        ),
      );
    }
    return SizedBox(
      width: ancho,
      height: alto,
      child: CustomPaint(painter: _PintorMiniGrafica(valores, color)),
    );
  }
}

class _PintorMiniGrafica extends CustomPainter {
  _PintorMiniGrafica(this.valores, this.color);
  final List<int> valores;
  final Color color;

  @override
  void paint(Canvas lienzo, Size tamano) {
    final minimo = valores.reduce((a, b) => a < b ? a : b).toDouble();
    final maximo = valores.reduce((a, b) => a > b ? a : b).toDouble();
    final rango = maximo - minimo == 0 ? 1 : maximo - minimo;
    final paso = tamano.width / (valores.length - 1);

    final puntos = [
      for (var i = 0; i < valores.length; i++)
        Offset(i * paso, tamano.height - ((valores[i] - minimo) / rango) * (tamano.height - 6) - 3),
    ];

    final linea = Path()..moveTo(puntos.first.dx, puntos.first.dy);
    for (final punto in puntos.skip(1)) {
      linea.lineTo(punto.dx, punto.dy);
    }

    // Relleno suave bajo la línea, para que se lea la forma de un vistazo.
    final relleno = Path.from(linea)
      ..lineTo(puntos.last.dx, tamano.height)
      ..lineTo(puntos.first.dx, tamano.height)
      ..close();
    lienzo.drawPath(relleno, Paint()..color = color.withValues(alpha: 0.12));

    lienzo.drawPath(
      linea,
      Paint()
        ..color = color
        ..strokeWidth = 1.8
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
    // El último punto marcado: es el precio de hoy.
    lienzo.drawCircle(puntos.last, 2.6, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PintorMiniGrafica anterior) =>
      anterior.valores != valores || anterior.color != color;
}
