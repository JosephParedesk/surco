import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tablero/configuracion.dart';
import 'package:tablero/dependencias.dart';
import 'package:tablero/estado/preferencias.dart';
import 'package:tablero/presentation/app.dart';
import 'package:tablero/pruebas/api_falsa.dart';

import 'falsos.dart';

/// El apartado para cambiar la dirección del servidor es una puerta de mantenimiento: solo la ve
/// la cuenta de soporte. Un productor que entre a la ayuda no debe encontrarse con eso.
void main() {
  /// La cuenta de soporte, con una clave que solo existe en esta prueba.
  const claveDePrueba = 'prueba-123';

  ApiFalsa conSoporte() => ApiFalsa()
    ..usuarios.add({
      'id': 2,
      'nombre': 'Soporte Surco',
      'telefono': telefonoDeSoporte,
      'clave': claveDePrueba,
    });

  Future<Preferencias> abrirAyuda(WidgetTester tester, ApiFalsa api, {String? telefono, String? clave}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    final preferencias = Preferencias(almacen: AlmacenEnMemoria());
    await tester.pumpWidget(SurcoApp(
      estado: crearEstado(client: api.client, preferencias: preferencias),
      preferencias: preferencias,
    ));
    await tester.pumpAndSettle();

    if (telefono != null) {
      await tester.tap(find.text('Registrar'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('celular')), telefono);
      await tester.enterText(find.byKey(const Key('clave')), clave!);
      await tester.tap(find.text('Entrar'));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Ayuda'));
    await tester.pumpAndSettle();
    return preferencias;
  }

  Future<void> bajarHasta(WidgetTester tester, Finder destino) async {
    final lista = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(destino, 220, scrollable: lista);
    // Un empujón de más: lo que queda al borde de abajo lo tapa la barra de navegación.
    await tester.drag(lista, const Offset(0, -400));
    await tester.pumpAndSettle();
  }

  testWidgets('sin sesión la ayuda no muestra la dirección del servidor', (tester) async {
    await abrirAyuda(tester, conSoporte());

    expect(find.text('Dirección del servidor'), findsNothing);
    expect(find.byKey(const Key('url-api')), findsNothing);
  });

  testWidgets('una cuenta cualquiera tampoco la ve', (tester) async {
    // Don Efraín, el productor que trae el backend falso.
    await abrirAyuda(tester, conSoporte(), telefono: '3001234567', clave: '123456');

    await bajarHasta(tester, find.text('¿Le cuesta leer la pantalla?'));
    expect(find.text('¿Le cuesta leer la pantalla?'), findsOneWidget, reason: 'sí ve los ajustes normales');
    expect(find.byKey(const Key('url-api')), findsNothing);
  });

  testWidgets('la cuenta de soporte la ve y puede cambiar la dirección', (tester) async {
    final api = conSoporte();
    final preferencias = await abrirAyuda(tester, api, telefono: telefonoDeSoporte, clave: claveDePrueba);

    await bajarHasta(tester, find.byKey(const Key('url-api')));
    expect(find.text('Dirección del servidor'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('url-api')), 'http://192.168.1.14:8081');
    await bajarHasta(tester, find.byKey(const Key('guardar-url')));
    await tester.tap(find.byKey(const Key('guardar-url')));
    await tester.pumpAndSettle();

    expect(preferencias.urlApi, 'http://192.168.1.14:8081');
    // La siguiente consulta ya sale para la dirección nueva, sin reiniciar la aplicación.
    expect(api.peticiones.last.url.toString(), startsWith('http://192.168.1.14:8081/api/'));
  });

  testWidgets('volver a la de fábrica deja la dirección con la que se instaló', (tester) async {
    final api = conSoporte();
    final preferencias = await abrirAyuda(tester, api, telefono: telefonoDeSoporte, clave: claveDePrueba);

    await bajarHasta(tester, find.byKey(const Key('url-api')));
    await tester.enterText(find.byKey(const Key('url-api')), 'http://otra-direccion:9000');
    await bajarHasta(tester, find.byKey(const Key('guardar-url')));
    await tester.tap(find.byKey(const Key('guardar-url')));
    await tester.pumpAndSettle();
    expect(preferencias.urlApi, 'http://otra-direccion:9000');

    // El aviso de abajo tapa los botones mientras está en pantalla: se espera a que se vaya.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await bajarHasta(tester, find.byKey(const Key('url-de-fabrica')));
    await tester.tap(find.byKey(const Key('url-de-fabrica')));
    await tester.pumpAndSettle();

    expect(preferencias.urlApi, isEmpty);
    expect(api.peticiones.last.url.toString(), isNot(contains('otra-direccion')));
  });
}
