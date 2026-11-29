import 'package:flutter/material.dart';

import '../../domain/model/registro_precio.dart';
import '../tema.dart';
import '../tendencia_visual.dart';

Color colorTendencia(Tendencia tendencia) => switch (tendencia) {
      Tendencia.subio => Colores.naranja,
      Tendencia.igual => Colores.apagado,
      Tendencia.bajo => Colores.verdeOscuro,
    };

class InsigniaTendencia extends StatelessWidget {
  const InsigniaTendencia({super.key, required this.tendencia});
  final Tendencia tendencia;

  @override
  Widget build(BuildContext context) {
    final background = switch (tendencia) {
      Tendencia.subio => Colores.naranjaSuave,
      Tendencia.igual => const Color(0xFFEFEDE8),
      Tendencia.bajo => Colores.verdeSuave,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(tendencia.icon, size: 16, color: colorTendencia(tendencia)),
          const SizedBox(width: 4),
          Text(tendencia.label, style: TextStyle(fontWeight: FontWeight.w700, color: colorTendencia(tendencia))),
        ],
      ),
    );
  }
}
