import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tablero/dependencias.dart';
import 'package:tablero/presentation/app.dart';
import 'package:tablero/pruebas/api_falsa.dart';

/// La lista de precios de la app muestra, además del precio, cómo viene y qué tan viejo es el dato.
void main() {
  // Hora fija: la prueba da lo mismo hoy, a medianoche o dentro de un año.
  final hoy = DateTime(2026, 10, 9, 10);
  DateTime hace(int dias) => hoy.subtract(Duration(days: dias));

  testWidgets('cada precio muestra la variación de la semana y avisa si el dato está viejo', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    final api = ApiFalsa()
      // Papa: esta semana a 110.000, la pasada a 100.000 -> subió un 10 %.
      ..sembrarPrecio(1, 1, 4, 110000, 'SUBE', 'Doña Rosa', hace(1))
      ..sembrarPrecio(1, 1, 4, 110000, 'IGUAL', 'Doña Rosa', hace(3))
      ..sembrarPrecio(1, 1, 4, 100000, 'IGUAL', 'Don Efraín', hace(8))
      ..sembrarPrecio(1, 1, 4, 100000, 'IGUAL', 'Don Efraín', hace(10))
      // Hortensia: nadie reporta hace doce días.
      ..sembrarPrecio(15, 1, 3, 20000, 'IGUAL', 'Luz Marina', hace(12));

    await tester.pumpWidget(SurcoApp(estado: crearEstado(client: api.client, urlApi: 'http://api', reloj: () => hoy)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Precios'));
    await tester.pumpAndSettle();

    expect(find.text('+10 %'), findsOneWidget);
    expect(find.text('hace 12 días'), findsOneWidget);
  });
}
