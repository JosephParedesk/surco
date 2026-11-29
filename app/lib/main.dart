import 'package:flutter/material.dart';

import 'package:surco/dependencias.dart';
import 'presentation/app.dart';

Future<void> main() async {
  // Los ajustes se leen del celular antes de dibujar, para que la aplicación no arranque con la
  // letra normal y cambie de tamaño un instante después.
  WidgetsFlutterBinding.ensureInitialized();
  final preferencias = await crearPreferencias();
  runApp(SurcoApp(
    estado: crearEstado(preferencias: preferencias),
    preferencias: preferencias,
  ));
}
