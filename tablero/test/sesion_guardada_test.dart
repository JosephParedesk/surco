import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tablero/dependencias.dart';
import 'package:tablero/estado/preferencias.dart';
import 'package:tablero/estado/sesion_local.dart';
import 'package:tablero/presentation/app.dart';
import 'package:tablero/pruebas/api_falsa.dart';

import 'falsos.dart';

/// La sesión se queda guardada en el celular. Un productor en la plaza, con el bulto en una mano
/// y el celular en la otra, no va a escribir su número y su clave cada vez que abre la
/// aplicación; el token del servidor dura treinta días y se aprovechan todos.
void main() {
  /// Un token con la forma de los del servidor (tres partes separadas por punto) que vence
  /// cuando se le diga. No está firmado: aquí nadie lo verifica, solo se le lee la fecha.
  String tokenQueVence(DateTime cuando) {
    String parte(Map<String, Object?> datos) =>
        base64Url.encode(utf8.encode(jsonEncode(datos))).replaceAll('=', '');
    return '${parte({'alg': 'HS256'})}.'
        '${parte({'sub': '1', 'exp': cuando.millisecondsSinceEpoch ~/ 1000})}.firma';
  }

  group('guardar y volver a leer', () {
    test('al entrar queda guardada, y la siguiente apertura ya trae la sesión', () async {
      final almacen = AlmacenEnMemoria();
      final api = ApiFalsa();

      final estado = crearEstado(client: api.client, urlApi: 'http://api', almacen: almacen);
      expect(await estado.entrar('3001234567', '123456'), isNull);
      expect(estado.usuarioActual?.nombre, 'Don Efraín');
      expect(almacen.valores['sesion'], isNotNull, reason: 'se guardó en el celular');

      // Se cierra y se vuelve a abrir la aplicación: el mismo almacenamiento, un estado nuevo.
      final otraVez = crearEstado(client: api.client, urlApi: 'http://api', almacen: almacen);
      expect(otraVez.usuarioActual?.nombre, 'Don Efraín');
      expect(otraVez.usuarioActual?.telefono, '3001234567');
    });

    test('cerrar sesión la borra: la siguiente apertura pide entrar otra vez', () async {
      final almacen = AlmacenEnMemoria();
      final api = ApiFalsa();

      final estado = crearEstado(client: api.client, urlApi: 'http://api', almacen: almacen);
      await estado.entrar('3001234567', '123456');
      estado.cerrarSesion();
      // `cerrarSesion` no espera al disco para no trabar la pantalla.
      await Future<void>.delayed(Duration.zero);

      expect(almacen.valores['sesion'], isEmpty);
      expect(crearEstado(client: api.client, urlApi: 'http://api', almacen: almacen).usuarioActual,
          isNull);
    });

    test('un token ya vencido no se restaura', () {
      final ahora = DateTime(2026, 10, 11);
      final almacen = AlmacenEnMemoria({
        'sesion': jsonEncode({
          'token': tokenQueVence(ahora.subtract(const Duration(days: 1))),
          'id': 1,
          'nombre': 'Don Efraín',
          'telefono': '3001234567',
        }),
      });

      expect(SesionLocal(almacen).leer(ahora: ahora), isNull);
    });

    test('un token que todavía sirve sí se restaura', () {
      final ahora = DateTime(2026, 10, 11);
      final almacen = AlmacenEnMemoria({
        'sesion': jsonEncode({
          'token': tokenQueVence(ahora.add(const Duration(days: 29))),
          'id': 1,
          'nombre': 'Don Efraín',
          'telefono': '3001234567',
        }),
      });

      expect(SesionLocal(almacen).leer(ahora: ahora)?.usuario.nombre, 'Don Efraín');
    });

    test('si lo guardado está dañado se empieza sin sesión, sin romper nada', () {
      final almacen = AlmacenEnMemoria({'sesion': 'esto no es json'});

      expect(SesionLocal(almacen).leer(ahora: DateTime(2026, 10, 11)), isNull);
    });
  });

  testWidgets('al volver a abrir la aplicación no pide iniciar sesión', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    final almacen = AlmacenEnMemoria();
    final api = ApiFalsa();

    Future<void> abrirLaApp() async {
      final preferencias = Preferencias(almacen: almacen);
      await tester.pumpWidget(SurcoApp(
        estado: crearEstado(client: api.client, urlApi: 'http://api', almacen: almacen),
        preferencias: preferencias,
      ));
      await tester.pumpAndSettle();
    }

    await abrirLaApp();
    await tester.tap(find.text('Registrar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('celular')), '3001234567');
    await tester.enterText(find.byKey(const Key('clave')), '123456');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Entrar'), findsNothing, reason: 'ya entró');

    // Se cierra la aplicación y se vuelve a abrir.
    await abrirLaApp();
    await tester.tap(find.text('Registrar'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('clave')), findsNothing, reason: 'no vuelve a pedir la clave');
  });
}
