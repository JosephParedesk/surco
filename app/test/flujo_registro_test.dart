import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:surco/dependencias.dart';
import 'package:surco/presentation/app.dart';

import 'package:surco/pruebas/api_falsa.dart';
import 'package:surco/ui/iconos_producto.dart';

import 'falsos.dart';

/// Prueba de aceptación: un productor inicia sesión y registra un precio (HU-04, HU-05, HU-08).
void main() {
  testWidgets('registrar un precio de principio a fin', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    final api = ApiFalsa();
    await tester.pumpWidget(SurcoApp(estado: crearEstado(client: api.client, urlApi: 'http://api')));
    await tester.pumpAndSettle();
    expect(find.text('¿Qué desea hacer hoy?'), findsOneWidget);
    expect(find.text('Todavía no hay precios registrados. ¡Registre el primero!'), findsOneWidget);

    await tester.tap(find.text('Registrar'));
    await tester.pumpAndSettle();
    expect(find.text('Inicie sesión para registrar un precio.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('celular')), '3001234567');
    await tester.enterText(find.byKey(const Key('clave')), 'equivocada');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Número o contraseña incorrectos.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('clave')), '123456');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Qué producto vendió?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'hort');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hortensia'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Plaza de Mercado de Valle Alto'));
    await tester.pumpAndSettle();
    expect(find.text('¿A qué precio vendió cada canastilla?'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('precio')), '10000');
    await tester.tap(find.text('Subió'));
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar precio'));
    await tester.pumpAndSettle();

    expect(find.text('¡Precio guardado!'), findsOneWidget);
    expect(api.precios.single['precio'], 10000); // quedó en el servidor

    await tester.tap(find.text('Volver al inicio'));
    await tester.pumpAndSettle();
    expect(find.text('Hortensia'), findsOneWidget); // aparece en "Precios de hoy"
  });

  testWidgets('sin conexión muestra el aviso y permite reintentar', (tester) async {
    final hoy = DateTime(2026, 10, 9, 10);
    final api = ApiFalsa()..sinRed = true;
    await tester.pumpWidget(
        SurcoApp(estado: crearEstado(client: api.client, urlApi: 'http://api', reloj: () => hoy)));
    await tester.pumpAndSettle();
    expect(find.textContaining('No hay conexión'), findsOneWidget);

    api
      ..sinRed = false
      ..sembrarPrecio(1, 1, 4, 95000, 'BAJA', 'Don Jorge', hoy);
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Papa'), findsOneWidget);
  });

  testWidgets('sin señal el precio queda en el celular y la pantalla lo dice (HU-12)', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    final api = ApiFalsa();
    final estado = crearEstado(client: api.client, urlApi: 'http://api', almacen: AlmacenEnMemoria());
    await tester.pumpWidget(SurcoApp(estado: estado));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Registrar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('celular')), '3001234567');
    await tester.enterText(find.byKey(const Key('clave')), '123456');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'hort');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hortensia'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Plaza de Mercado de Valle Alto'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('precio')), '10000');
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();

    api.sinRed = true; // en el mercado se fue la señal
    await tester.tap(find.text('Guardar precio'));
    await tester.pumpAndSettle();

    expect(find.text('Guardado en su celular'), findsOneWidget);
    expect(api.precios, isEmpty);

    await tester.tap(find.text('Registrar otro precio'));
    await tester.pumpAndSettle();
    expect(find.text('1 precio guardado en su celular espera señal para enviarse.'), findsOneWidget);

    api.sinRed = false; // volvió la señal
    await estado.enviarPendientes();
    await tester.pumpAndSettle();
    expect(api.precios.single['precio'], 10000);
    expect(find.byKey(const Key('aviso-sin-senal')), findsNothing);
  });

  testWidgets('agregar un producto que no está en la lista y registrar su precio (HU-14)', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    final api = ApiFalsa();
    await tester.pumpWidget(SurcoApp(estado: crearEstado(client: api.client, urlApi: 'http://api')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Registrar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('celular')), '3001234567');
    await tester.enterText(find.byKey(const Key('clave')), '123456');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    // Busca un producto que no existe y aparece la opción de agregarlo.
    await tester.enterText(find.byType(TextField).first, 'Uchuva');
    await tester.pumpAndSettle();
    expect(find.textContaining('No encontramos'), findsOneWidget);
    await tester.tap(find.byKey(const Key('agregar-producto')));
    await tester.pumpAndSettle();

    // El formulario propone una figura a partir del nombre; el productor puede cambiarla.
    // "uchuva" es una palabra conocida: le corresponde el emoji 🍊, que se dibuja como una naranja.
    expect(find.text('Agregar un producto'), findsOneWidget);
    expect(find.byIcon(figuraDeEmoji('🍊').$1), findsWidgets);
    await tester.drag(find.byType(ListView), const Offset(0, -500)); // el botón queda más abajo
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('guardar-producto')));
    await tester.pumpAndSettle();

    // Queda creado y el registro del precio sigue en el paso del mercado.
    expect(api.productos.last['nombre'], 'Uchuva');
    expect(api.productos.last['creadoPor'], 1);
    expect(find.text('¿Dónde lo vendió?'), findsOneWidget);

    await tester.tap(find.text('Plaza de Mercado de Valle Alto'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('precio')), '12000');
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar precio'));
    await tester.pumpAndSettle();

    expect(find.text('¡Precio guardado!'), findsOneWidget);
    expect(api.precios.single['precio'], 12000);
  });
}
