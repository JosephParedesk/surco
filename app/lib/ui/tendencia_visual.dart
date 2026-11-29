import 'package:flutter/material.dart';

import '../domain/model/registro_precio.dart';

/// Cómo se ve cada tendencia. El texto y el ícono son de presentación, no del dominio.
extension TendenciaVisual on Tendencia {
  String get label => switch (this) {
        Tendencia.subio => 'Subió',
        Tendencia.igual => 'Igual',
        Tendencia.bajo => 'Bajó',
      };

  IconData get icon => switch (this) {
        Tendencia.subio => Icons.trending_up_rounded,
        Tendencia.igual => Icons.remove_rounded,
        Tendencia.bajo => Icons.trending_down_rounded,
      };
}
