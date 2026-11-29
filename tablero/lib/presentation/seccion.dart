import 'package:flutter/material.dart';

enum Seccion {
  inicio('Inicio', Icons.home_rounded),
  // Solo en la web: la estadística de la comunidad (HU-10). En un celular no cabe, y además
  // quien reporta un precio en la plaza no está para leer gráficas.
  tablero('Tablero', Icons.insights_rounded),
  // Solo para las cuentas administradoras: cómo se está usando la plataforma. La pestaña
  // aparece cuando el servidor acepta la consulta del panel; el permiso lo decide él.
  monitoreo('Monitoreo', Icons.query_stats_rounded),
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
