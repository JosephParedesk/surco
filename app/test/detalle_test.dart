import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:surco/dependencias.dart';
import 'package:surco/presentation/app.dart';
import 'package:surco/pruebas/api_falsa.dart';

void main() {
  final hoy = DateTime(2026, 10, 9, 10);
  DateTime hace(int dias) => hoy.subtract(Duration(days: dias));

  Future<void> abrirDetalleDePapa(WidgetTester tester, ApiFalsa api) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(SurcoApp(
      estado: crearEstado(client: api.client, urlApi: 'http://api', reloj: () => hoy),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Precios'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver historial →').first);
    await tester.pumpAndSettle();
  }

  Future<void> bajarHasta(WidgetTester tester, Finder destino) async {
    final lista = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(destino, 220, scrollable: lista);
    await tester.pumpAndSettle();
  }

  testWidgets('el detalle dice en qué mercado se está pagando mejor y cuánta diferencia hay',
      (tester) async {
    final api = ApiFalsa()
      // La Plaza paga el bulto de papa a 120.000 y el acopio de la vereda a 100.000.
      ..sembrarPrecio(1, 1, 4, 120000, 'IGUAL', 'Doña Rosa', hace(1))
      ..sembrarPrecio(1, 1, 4, 120000, 'IGUAL', 'Don Efraín', hace(3))
      ..sembrarPrecio(1, 4, 4, 100000, 'IGUAL', 'Luz Marina', hace(2))
      ..sembrarPrecio(1, 4, 4, 100000, 'IGUAL', 'Luz Marina', hace(4));

    await abrirDetalleDePapa(tester, api);
    await bajarHasta(tester, find.text('¿Dónde se está pagando mejor?'));

    expect(find.text('¿Dónde se está pagando mejor?'), findsOneWidget);
    expect(find.text('Precio típico por bulto en cada mercado.'), findsOneWidget);
    // Los dos mercados, y la diferencia entre el que mejor paga y el que menos.
    expect(find.text('Plaza de Mercado de Valle Alto'), findsWidgets);
    expect(find.text('Acopio de la vereda'), findsWidgets);
    expect(find.textContaining('20.000 de diferencia por bulto'), findsOneWidget);
  });

  testWidgets('con un solo mercado no se muestra la comparación, porque no hay nada que comparar',
      (tester) async {
    final api = ApiFalsa()..sembrarPrecio(1, 1, 4, 120000, 'IGUAL', 'Doña Rosa', hace(1));

    await abrirDetalleDePapa(tester, api);

    expect(find.text('¿Dónde se está pagando mejor?'), findsNothing);
  });

  testWidgets('la gráfica por mercado no mezcla unidades: usa la más reportada y avisa de las otras',
      (tester) async {
    final api = ApiFalsa()
      ..sembrarPrecio(1, 1, 4, 120000, 'IGUAL', 'Doña Rosa', hace(1))
      ..sembrarPrecio(1, 1, 4, 118000, 'IGUAL', 'Don Efraín', hace(1)) // el mismo día: un solo punto
      ..sembrarPrecio(1, 4, 4, 100000, 'IGUAL', 'Luz Marina', hace(2))
      ..sembrarPrecio(1, 4, 3, 6000, 'IGUAL', 'Luz Marina', hace(3)); // por canastilla

    await abrirDetalleDePapa(tester, api);
    await bajarHasta(tester, find.text('Precio por mercado'));

    expect(find.text('Por bulto, un punto por día. Cada color es un mercado distinto.'), findsOneWidget);
    expect(find.textContaining('No incluye los precios por canastilla'), findsOneWidget);
  });

  testWidgets('el precio que respalda otra persona sale marcado «confirmado» (HU-11)', (tester) async {
    final api = ApiFalsa()
      ..sembrarPrecio(1, 1, 4, 100000, 'IGUAL', 'Doña Rosa', hace(1))
      ..sembrarPrecio(1, 1, 4, 105000, 'IGUAL', 'Don Efraín', hace(2)) // parecido y un día antes
      ..sembrarPrecio(1, 4, 4, 100000, 'IGUAL', 'Luz Marina', hace(1)); // sola en su mercado

    await abrirDetalleDePapa(tester, api);
    await bajarHasta(tester, find.text('Quién reportó cada precio'));
    await bajarHasta(tester, find.text('Luz Marina'));

    expect(find.text('confirmado'), findsNWidgets(2));
  });

  testWidgets('el precio disparatado sale marcado «revisar» en la lista, sin borrarse (HU-11)',
      (tester) async {
    final api = ApiFalsa();
    for (final (i, precio) in [100000, 102000, 98000, 101000, 99000, 100000].indexed) {
      api.sembrarPrecio(1, 1, 4, precio, 'IGUAL', 'Doña Rosa', hace(i + 1));
    }
    api.sembrarPrecio(1, 1, 4, 10000, 'IGUAL', 'Don Efraín', hace(1)); // le faltó un cero

    await abrirDetalleDePapa(tester, api);
    await bajarHasta(tester, find.text('Quién reportó cada precio'));
    await bajarHasta(tester, find.text('revisar'));

    // Una sola marca, y el precio sigue en la lista junto a ella.
    expect(find.text('revisar'), findsOneWidget);
    expect(
      find.ancestor(of: find.text('revisar'), matching: find.byType(Wrap)),
      isNot(findsNothing),
    );
    expect(
      find.descendant(
        of: find.ancestor(of: find.text('revisar'), matching: find.byType(Wrap)).first,
        matching: find.text(r'$10.000'),
      ),
      findsOneWidget,
    );
  });
}
