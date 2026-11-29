import 'package:flutter/material.dart';

import 'package:tablero/dependencias.dart';
import 'presentation/app.dart';

Future<void> main() async {
  // Los ajustes se leen del navegador antes de dibujar, para que no arranque con la letra
  // normal y cambie de tamaño un instante después.
  WidgetsFlutterBinding.ensureInitialized();
  final preferencias = await crearPreferencias();
  runApp(SurcoApp(
    estado: crearEstado(preferencias: preferencias),
    preferencias: preferencias,
  ));
}
