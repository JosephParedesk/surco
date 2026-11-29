import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tablero/dependencias.dart';
import 'package:tablero/domain/model/producto.dart';
import 'package:tablero/domain/model/registro_precio.dart';
import 'package:tablero/domain/usecase/consultar_alertas.dart';
import 'package:tablero/estado/preferencias.dart';
import 'package:tablero/presentation/app.dart';
import 'package:tablero/pruebas/api_falsa.dart';

import 'falsos.dart';

void main() {
  final hoy = DateTime(2026, 10, 9, 10);

  RegistroPrecio precioDe(Producto producto, int precio, {int dias = 0}) => RegistroPrecio(
        id: precio,
        producto: producto,
        mercado: plaza,
        unidad: producto.unidadPorDefecto,
        precio: precio,
        tendencia: Tendencia.igual,
        reportadoPor: 'Doña Rosa',
        fecha: hoy.subtract(Duration(days: dias)),
      );

  group('ConsultarAlertas (HU-13)', () {
    test('avisa del cambio en un producto seguido, frente al precio que el productor ya vio', () {
      final alertas = ConsultarAlertas.deSeguidos(
        [precioDe(papa, 120000), precioDe(mora, 90000)],
        seguidos: {papa.id},
        preciosVistos: {papa.id: 100000},
      );

      expect(alertas, hasLength(1));
      expect(alertas.first.producto.nombre, 'Papa');
      expect(alertas.first.precioAnterior, 100000);
      expect(alertas.first.precioNuevo, 120000);
      expect(alertas.first.subio, isTrue);
      expect(alertas.first.variacion, closeTo(0.2, 0.001));
    });

    test('no avisa de productos que no sigue', () {
      final alertas = ConsultarAlertas.deSeguidos(
        [precioDe(mora, 90000)],
        seguidos: {papa.id},
        preciosVistos: {mora.id: 50000},
      );

      expect(alertas, isEmpty);
    });

    test('no avisa la primera vez: sin un precio visto antes no hay con qué comparar', () {
      final alertas = ConsultarAlertas.deSeguidos(
        [precioDe(papa, 120000)],
        seguidos: {papa.id},
        preciosVistos: const {},
      );

      expect(alertas, isEmpty);
    });

    test('no avisa si el precio sigue siendo el mismo', () {
      final alertas = ConsultarAlertas.deSeguidos(
        [precioDe(papa, 120000)],
        seguidos: {papa.id},
        preciosVistos: {papa.id: 120000},
      );

      expect(alertas, isEmpty);
    });

    test('el cambio más fuerte va primero, porque es el que cambia la decisión', () {
      final alertas = ConsultarAlertas.deSeguidos(
        [precioDe(papa, 110000), precioDe(mora, 150000)],
        seguidos: {papa.id, mora.id},
        preciosVistos: {papa.id: 100000, mora.id: 100000},
      );

      expect(alertas.map((a) => a.producto.nombre), ['Mora', 'Papa']);
    });

    test('solo cuenta el precio más reciente de cada producto', () {
      final alertas = ConsultarAlertas.deSeguidos(
        [precioDe(papa, 120000), precioDe(papa, 100000, dias: 2)],
        seguidos: {papa.id},
        preciosVistos: {papa.id: 100000},
      );

      expect(alertas, hasLength(1));
      expect(alertas.first.precioNuevo, 120000);
    });
  });

  testWidgets('el inicio avisa del cambio y el aviso se va al dar por visto', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    final api = ApiFalsa()..sembrarPrecio(1, 1, 4, 120000, 'SUBE', 'Doña Rosa', hoy);
    // El productor sigue la papa y la última vez la vio a 100.000.
    final preferencias = Preferencias(
        almacen: AlmacenEnMemoria({'favoritos': '1', 'precios_vistos': '1:100000'}));

    await tester.pumpWidget(SurcoApp(
      estado: crearEstado(client: api.client, urlApi: 'http://api', reloj: () => hoy),
      preferencias: preferencias,
    ));
    await tester.pumpAndSettle();

    expect(find.text('Cambió el precio de un producto suyo'), findsOneWidget);
    expect(find.text('de \$100.000 a \$120.000 por bulto'), findsOneWidget);
    expect(find.text('+20 %'), findsOneWidget);

    await tester.tap(find.text('Entendido'));
    await tester.pumpAndSettle();

    expect(find.text('Cambió el precio de un producto suyo'), findsNothing);
    expect(preferencias.preciosVistos[1], 120000);
  });

  testWidgets('al empezar a seguir un producto no aparece un aviso de inmediato', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    final api = ApiFalsa()..sembrarPrecio(1, 1, 4, 120000, 'IGUAL', 'Doña Rosa', hoy);
    final preferencias = Preferencias(almacen: AlmacenEnMemoria());

    await tester.pumpWidget(SurcoApp(
      estado: crearEstado(client: api.client, urlApi: 'http://api', reloj: () => hoy),
      preferencias: preferencias,
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Precios'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Agregar a mis cultivos').first);
    await tester.pumpAndSettle();

    expect(preferencias.preciosVistos[1], 120000);

    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Cambió el precio'), findsNothing);
  });
}
