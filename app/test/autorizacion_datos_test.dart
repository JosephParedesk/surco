import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:surco/dependencias.dart';
import 'package:surco/presentation/app.dart';
import 'package:surco/pruebas/api_falsa.dart';

/// HU-09: la Ley 1581 de 2012 exige autorización previa, expresa e informada para tratar datos
/// personales. El nombre y el celular del productor lo son, y el nombre queda visible para todos.
///
/// En el piloto las cuentas ya no se crean solas desde la aplicación: las crea el equipo en los
/// talleres, con la persona presente y con la autorización firmada en papel. Ese cambio es
/// justamente por esta ley — una casilla marcada por el administrador en nombre de otra persona
/// no sería una autorización válida —, así que estas pruebas cubren las dos caras: que nadie se
/// pueda registrar solo, y que el equipo no pueda crear una cuenta sin dejar la constancia.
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

  Future<void> iniciarSesion(WidgetTester tester) async {
    await tester.tap(find.text('Registrar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('celular')), '3001234567');
    await tester.enterText(find.byKey(const Key('clave')), '123456');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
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

  group('el equipo crea las cuentas', () {
    Future<ApiFalsa> abrirAdministracion(WidgetTester tester) async {
      final api = await abrir(tester, comoAdmin: true);
      await iniciarSesion(tester);
      await tester.tap(find.text('Ayuda'));
      await tester.pumpAndSettle();
      await bajarYTocar(tester, find.byKey(const Key('abrir-administracion')));
      await tester.tap(find.text('Crear cuenta de un productor'));
      await tester.pumpAndSettle();
      return api;
    }

    Future<void> llenar(WidgetTester tester) async {
      await tester.enterText(find.byKey(const Key('admin-nombre')), 'Marleny Rozo');
      await tester.enterText(find.byKey(const Key('admin-celular')), '3105550011');
      await tester.enterText(find.byKey(const Key('admin-clave')), 'secreta1');
      await tester.pumpAndSettle();
    }

    testWidgets('la constancia de la firma no viene marcada de antemano', (tester) async {
      await abrirAdministracion(tester);

      final casilla = tester.widget<CheckboxListTile>(find.byKey(const Key('autoriza-datos')));
      expect(casilla.value, isFalse);
      expect(find.text('El productor firmó la autorización'), findsOneWidget);
    });

    testWidgets('sin la constancia no se puede guardar', (tester) async {
      final api = await abrirAdministracion(tester);
      await llenar(tester);

      final guardar = tester.widget<FilledButton>(find.byKey(const Key('admin-guardar')));
      expect(guardar.onPressed, isNull, reason: 'el botón debe estar apagado sin la constancia');
      expect(api.usuarios, hasLength(1));
    });

    testWidgets('con la constancia sí se crea la cuenta', (tester) async {
      final api = await abrirAdministracion(tester);
      await llenar(tester);

      await tester.tap(find.byKey(const Key('autoriza-datos')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('admin-guardar')));
      await tester.pumpAndSettle();

      expect(api.usuarios.last['nombre'], 'Marleny Rozo');
      expect(api.usuarios.last['telefono'], '3105550011');
      expect(find.textContaining('Cuenta creada'), findsOneWidget);
    });

    testWidgets('el texto que se le lee al productor antes de firmar sigue a la mano',
        (tester) async {
      await abrirAdministracion(tester);

      await tester.tap(find.text('Leer qué se guarda y qué derechos tiene'));
      await tester.pumpAndSettle();

      expect(find.textContaining('guarda su nombre y su número de celular'), findsOneWidget);
      expect(find.textContaining('registra cómo se usa'), findsOneWidget,
          reason: 'el monitoreo también se le debe informar a la persona');
    });
  });

  group('la administración es solo del equipo', () {
    testWidgets('una cuenta de productor normal no ve la administración', (tester) async {
      await abrir(tester);
      await iniciarSesion(tester);
      await tester.tap(find.text('Ayuda'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('abrir-administracion')), findsNothing);
    });

    testWidgets('sin sesión tampoco', (tester) async {
      await abrir(tester);
      await tester.tap(find.text('Ayuda'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('abrir-administracion')), findsNothing);
    });
  });
}
