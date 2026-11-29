import 'package:flutter/material.dart';

enum Seccion {
  inicio('Inicio', Icons.home_rounded),
  precios('Precios', Icons.search_rounded),
  registrar('Registrar', Icons.add_circle_rounded),
  // "Mis reportes" no cabe en una línea con cinco pestañas en un celular, y al partirse en dos
  // queda descuadrada: la barra solo acepta texto, no se le puede centrar. El título completo
  // sigue estando dentro de la pantalla.
  misReportes('Reportes', Icons.inventory_2_rounded),
  ayuda('Ayuda', Icons.help_rounded);

  const Seccion(this.label, this.icon);
  final String label;
  final IconData icon;
}
