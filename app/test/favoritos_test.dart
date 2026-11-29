import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:surco/dependencias.dart';
import 'package:surco/estado/preferencias.dart';
import 'package:surco/presentation/app.dart';
import 'package:surco/pruebas/api_falsa.dart';

import 'falsos.dart';

void main() {
  final hoy = DateTime(2026, 10, 9, 10);

  test('los productos que sigue el productor se guardan y se quitan en el celular', () async {
    final almacen = AlmacenEnMemoria();
    final preferencias = Preferencias(almacen: almacen);

    expect(preferencias.favoritos, isEmpty);

    await preferencias.alternarFavorito(1);
    await preferencias.alternarFavorito(15);
    expect(preferencias.favoritos, {1, 15});
    expect(almacen.valores['favoritos'], '1,15');

    // Volver a tocar la estrella lo quita.
    await preferencias.alternarFavorito(1);
    expect(preferencias.favoritos, {15});
    expect(almacen.valores['favoritos'], '15');
  });

  test('los productos que seguía siguen marcados al abrir de nuevo la aplicación', () {
    final preferencias = Preferencias(almacen: AlmacenEnMemoria({'favoritos': '1,15'}));

    expect(preferencias.esFavorito(1), isTrue);
    expect(preferencias.esFavorito(6), isFalse);
  });

  testWidgets('marcar un producto lo deja de primero y permite ver solo mis cultivos', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    final api = ApiFalsa()
      ..sembrarPrecio(1, 1, 4, 120000, 'IGUAL', 'Doña Rosa', hoy)
      ..sembrarPrecio(15, 1, 3, 20000, 'IGUAL', 'Luz Marina', hoy);
    final preferencias = Preferencias(almacen: AlmacenEnMemoria());

    await tester.pumpWidget(SurcoApp(
      estado: crearEstado(client: api.client, urlApi: 'http://api', reloj: () => hoy),
      preferencias: preferencias,
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Precios'));
    await tester.pumpAndSettle();

    // Mientras no siga nada, no se ofrece el filtro.
    expect(find.textContaining('Solo mis cultivos'), findsNothing);

    await tester.tap(find.byTooltip('Agregar a mis cultivos').last);
    await tester.pumpAndSettle();

    expect(preferencias.favoritos, {15});
    expect(find.text('Solo mis cultivos (1)'), findsOneWidget);

    await tester.tap(find.text('Solo mis cultivos (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Hortensia'), findsWidgets);
    expect(find.text('Papa'), findsNothing);
  });
}
