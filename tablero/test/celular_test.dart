import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tablero/dependencias.dart';
import 'package:tablero/pantalla_tablero.dart';
import 'package:tablero/presentation/app.dart';
import 'package:tablero/pruebas/api_falsa.dart';

/// El tablero se comparte pegando un enlace en el grupo de WhatsApp de la vereda, así que la
/// mayoría lo abre en el celular. Estas pruebas lo dibujan a ancho de teléfono: cualquier desborde
/// de los que antes rompían la página hace fallar la prueba sola, sin necesidad de mirarla.
void main() {
  final hoy = DateTime(2026, 10, 11, 10);

  Future<void> abrir(WidgetTester tester, Size pantalla, double escala) async {
    tester.view.physicalSize = pantalla;
    tester.view.devicePixelRatio = escala;
    addTearDown(tester.view.reset);

    final api = ApiFalsa()
      ..sembrarPrecio(1, 1, 4, 120000, 'SUBE', 'Rosa Delgado', hoy)
      ..sembrarPrecio(1, 4, 4, 100000, 'IGUAL', 'Luz Marina', hoy.subtract(const Duration(days: 1)))
      ..sembrarPrecio(7, 1, 3, 42000, 'BAJA', 'Efraín Castro', hoy.subtract(const Duration(days: 2)))
      ..sembrarPrecio(15, 4, 3, 20000, 'IGUAL', 'Rosa Delgado', hoy.subtract(const Duration(days: 3)));

    await tester.pumpWidget(SurcoApp(
      estado: crearEstado(client: api.client, urlApi: 'http://api', reloj: () => hoy),
    ));
    await tester.pumpAndSettle();
    // El tablero ya no es lo único que se ve: es una pestaña más, hay que entrar a ella.
    await tester.tap(find.text('Tablero'));
    await tester.pumpAndSettle();
  }

  testWidgets('en un celular el tablero se dibuja completo y sin desbordes', (tester) async {
    await abrir(tester, const Size(1170, 2532), 3); // iPhone 13: 390 x 844

    expect(find.text('Tablero de precios'), findsOneWidget);
    expect(find.byKey(const Key('abrir-filtros')), findsOneWidget);
    // Los botones de descarga siguen estando: en el celular pasan debajo del título.
    expect(find.text('Descargar Excel'), findsOneWidget);
  });

  testWidgets('en un celular angosto tampoco se desborda', (tester) async {
    await abrir(tester, const Size(720, 1520), 2); // 360 x 760, de los más angostos que se ven

    expect(find.text('Tablero de precios'), findsOneWidget);
  });

  testWidgets('en un celular los paneles van uno debajo de otro, no lado a lado', (tester) async {
    await abrir(tester, const Size(1170, 2532), 3);

    final apilados = tester.widgetList<Column>(find.byType(Column)).length;
    expect(apilados, greaterThan(0));
    // La fila de dos paneles no deja ninguna Row con dos paneles del mismo ancho: en el celular
    // cada panel ocupa todo el ancho disponible.
    final anchoDePantalla = tester.view.physicalSize.width / tester.view.devicePixelRatio;
    for (final panel in tester.renderObjectList<RenderBox>(find.byType(Panel))) {
      expect(panel.size.width, greaterThan(anchoDePantalla * 0.75),
          reason: 'un panel a media pantalla es ilegible en un celular');
    }
  });

  testWidgets('en el computador los paneles siguen yendo de a dos por fila', (tester) async {
    await abrir(tester, const Size(1440, 2400), 1);

    final anchos = tester
        .renderObjectList<RenderBox>(find.byType(Panel))
        .map((p) => p.size.width)
        .toList();
    expect(anchos.any((ancho) => ancho < 1440 * 0.6), isTrue,
        reason: 'en pantalla ancha debe haber paneles que comparten la fila');
  });
}
