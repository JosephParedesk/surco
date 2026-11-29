import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tablero/dependencias.dart';
import 'package:tablero/estado/preferencias.dart';
import 'package:tablero/presentation/app.dart';
import 'package:tablero/pruebas/api_falsa.dart';
import 'package:tablero/ui/fondo.dart';
import 'package:tablero/ui/tema.dart';

import 'falsos.dart';

void main() {
  // La paleta es global: se devuelve a lo normal para no afectar a las demás pruebas.
  tearDown(() => altoContraste = false);

  test('los ajustes arrancan apagados y se guardan en el celular al cambiarlos', () async {
    final almacen = AlmacenEnMemoria();
    final preferencias = Preferencias(almacen: almacen);

    expect(preferencias.letraGrande, isFalse);
    expect(preferencias.altoContraste, isFalse);

    await preferencias.cambiarLetraGrande(true);
    await preferencias.cambiarAltoContraste(true);

    expect(almacen.valores, {'letra_grande': 'si', 'alto_contraste': 'si'});
  });

  test('los ajustes que quedaron guardados se leen al abrir la aplicación', () {
    final preferencias = Preferencias(almacen: AlmacenEnMemoria({'letra_grande': 'si'}));

    expect(preferencias.letraGrande, isTrue);
    expect(preferencias.altoContraste, isFalse);
  });

  Future<Preferencias> abrirAyuda(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    final preferencias = Preferencias(almacen: AlmacenEnMemoria());
    await tester.pumpWidget(SurcoApp(
      estado: crearEstado(client: ApiFalsa().client, urlApi: 'http://api'),
      preferencias: preferencias,
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ayuda'));
    await tester.pumpAndSettle();
    return preferencias;
  }

  /// Los ajustes están al final de la ayuda: hay que bajar hasta ellos.
  Future<void> bajarHasta(WidgetTester tester, Finder destino) async {
    final lista = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(destino, 220, scrollable: lista);
    // Un empujón extra: lo que queda justo al borde de abajo lo tapa la barra de navegación.
    await tester.drag(lista, const Offset(0, -200));
    await tester.pumpAndSettle();
  }

  double escalaDelTexto(WidgetTester tester) =>
      MediaQuery.of(tester.element(find.byType(Scaffold))).textScaler.scale(10);

  testWidgets('prender la letra grande agranda el texto de toda la aplicación', (tester) async {
    await abrirAyuda(tester);
    expect(escalaDelTexto(tester), 10);

    await bajarHasta(tester, find.text('Letra grande'));
    await tester.tap(find.text('Letra grande'));
    await tester.pumpAndSettle();

    expect(escalaDelTexto(tester), greaterThan(12));
  });

  testWidgets('prender el alto contraste quita las figuras del fondo', (tester) async {
    await abrirAyuda(tester);
    expect(find.byType(FondoDeMarca), findsOneWidget);

    await bajarHasta(tester, find.text('Alto contraste'));
    await tester.tap(find.text('Alto contraste'));
    await tester.pumpAndSettle();

    expect(altoContraste, isTrue);
    expect(find.byType(FondoDeMarca), findsNothing);
  });
}
