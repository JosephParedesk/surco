import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tablero/dependencias.dart';
import 'package:tablero/presentation/app.dart';
import 'package:tablero/pruebas/api_falsa.dart';

/// HU-09: la Ley 1581 de 2012 exige autorización previa, expresa e informada para tratar datos
/// personales. El nombre y el celular del productor lo son, y el nombre queda visible para todos.
///
/// En el piloto las cuentas ya no se crean solas: las crea el equipo en los talleres, con la
/// persona presente y con la autorización firmada en papel. Crear cuentas se hace desde la
/// aplicación móvil; aquí solo se comprueba que el tablero no ofrezca registrarse.
void main() {
  Future<ApiFalsa> abrir(WidgetTester tester, {bool comoAdmin = false}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    final api = ApiFalsa();
    if (comoAdmin) api.usuarios.first['esAdmin'] = true;
    await tester.pumpWidget(
        SurcoApp(estado: crearEstado(client: api.client, urlApi: 'http://api')));
    await tester.pumpAndSettle();
    return api;
  }

  Future<void> bajarYTocar(WidgetTester tester, Finder destino) async {
    final lista = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(destino, 200, scrollable: lista);
    await tester.pumpAndSettle();
    await tester.tap(destino);
    await tester.pumpAndSettle();
  }

  group('nadie se registra solo', () {
    testWidgets('la pantalla de entrar no ofrece crear una cuenta', (tester) async {
      await abrir(tester);
      await tester.tap(find.text('Registrar'));
      await tester.pumpAndSettle();

      expect(find.text('Iniciar sesión'), findsOneWidget);
      expect(find.text('¿No tiene cuenta? Crear una'), findsNothing);
      expect(find.byKey(const Key('nombre')), findsNothing);
      expect(find.byKey(const Key('autoriza-datos')), findsNothing);
    });

    testWidgets('explica a quién pedirle la cuenta', (tester) async {
      await abrir(tester);
      await tester.tap(find.text('Registrar'));
      await tester.pumpAndSettle();

      expect(find.textContaining('las crea el equipo de Surco en los talleres'),
          findsOneWidget);
    });

    testWidgets('cualquiera puede leer qué se guarda y qué derechos tiene, sin cuenta',
        (tester) async {
      await abrir(tester);
      await tester.tap(find.text('Registrar'));
      await tester.pumpAndSettle();

      await bajarYTocar(tester, find.text('Qué datos se guardan'));

      expect(find.textContaining('guarda su nombre y su número de celular'), findsOneWidget);
      expect(find.textContaining('conocer, actualizar y corregir'), findsOneWidget);
      expect(find.textContaining('sin tener cuenta'), findsOneWidget);
    });
  });
}
