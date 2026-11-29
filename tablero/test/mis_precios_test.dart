import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tablero/dependencias.dart';
import 'package:tablero/domain/model/error_app.dart';
import 'package:tablero/domain/model/registro_precio.dart';
import 'package:tablero/domain/usecase/borrar_precio.dart';
import 'package:tablero/domain/usecase/corregir_precio.dart';
import 'package:tablero/presentation/app.dart';
import 'package:tablero/pruebas/api_falsa.dart';

import 'falsos.dart';

/// HU-15: cada productor corrige y borra lo que él reportó, y nada de lo ajeno.
void main() {
  final hoy = DateTime(2026, 10, 9, 10);

  RegistroPrecio mio({int id = 1, int precio = 120000}) => RegistroPrecio(
        id: id,
        producto: papa,
        mercado: plaza,
        unidad: bulto,
        precio: precio,
        tendencia: Tendencia.subio,
        reportadoPor: 'Don Efraín',
        fecha: hoy,
        usuarioId: 1,
      );

  group('CorregirPrecio', () {
    test('manda al servidor el precio corregido', () async {
      final repo = RepositorioPreciosFalso([mio()]);

      final corregido = await CorregirPrecio(repo).ejecutar(
        sesion: sesionDePrueba,
        catalogo: catalogoDePrueba,
        registro: mio(),
        precio: 95000,
        tendencia: Tendencia.bajo,
      );

      expect(repo.corregidos.single, {'id': 1, 'precio': 95000, 'tendencia': Tendencia.bajo});
      expect(corregido.precio, 95000);
      expect(corregido.tendencia, Tendencia.bajo);
    });

    test('sin sesión no se corrige nada', () {
      final repo = RepositorioPreciosFalso([mio()]);

      expect(
        () => CorregirPrecio(repo)
            .ejecutar(sesion: null, catalogo: catalogoDePrueba, registro: mio(), precio: 95000),
        throwsA(isA<ErrorApp>()),
      );
      expect(repo.corregidos, isEmpty);
    });

    test('un precio de cero o negativo no se guarda', () {
      final repo = RepositorioPreciosFalso([mio()]);

      expect(
        () => CorregirPrecio(repo)
            .ejecutar(sesion: sesionDePrueba, catalogo: catalogoDePrueba, registro: mio(), precio: 0),
        throwsA(isA<ErrorApp>()),
      );
      expect(repo.corregidos, isEmpty);
    });

    test('si no cambió nada no se molesta al servidor', () async {
      final repo = RepositorioPreciosFalso([mio()]);

      await CorregirPrecio(repo).ejecutar(
        sesion: sesionDePrueba,
        catalogo: catalogoDePrueba,
        registro: mio(),
        precio: 120000,
      );

      expect(repo.corregidos, isEmpty);
    });
  });

  group('BorrarPrecio', () {
    test('manda al servidor el borrado', () async {
      final repo = RepositorioPreciosFalso([mio()]);

      await BorrarPrecio(repo).ejecutar(sesion: sesionDePrueba, registro: mio());

      expect(repo.borrados, [1]);
    });

    test('sin sesión no se borra nada', () {
      final repo = RepositorioPreciosFalso([mio()]);

      expect(() => BorrarPrecio(repo).ejecutar(sesion: null, registro: mio()), throwsA(isA<ErrorApp>()));
      expect(repo.borrados, isEmpty);
    });
  });

  group('la pantalla "Mis reportes"', () {
    Future<ApiFalsa> entrarA(WidgetTester tester, ApiFalsa api) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.6;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(SurcoApp(
        estado: crearEstado(client: api.client, urlApi: 'http://api', reloj: () => hoy),
      ));
      await tester.pumpAndSettle();
      // Sin sesión la pestaña "Mis reportes" no existe: se entra por Registrar, que es el embudo
      // para iniciar sesión, y la pestaña aparece después.
      expect(find.text('Reportes'), findsNothing);
      await tester.tap(find.text('Registrar'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('celular')), '3001234567');
      await tester.enterText(find.byKey(const Key('clave')), '123456');
      await tester.tap(find.text('Entrar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reportes'));
      await tester.pumpAndSettle();
      return api;
    }

    testWidgets('muestra solo lo que reportó este productor', (tester) async {
      final api = ApiFalsa()
        ..sembrarPrecio(1, 1, 4, 120000, 'SUBE', 'Don Efraín', hoy)
        ..sembrarPrecio(15, 1, 3, 20000, 'IGUAL', 'Luz Marina', hoy, usuarioId: 2);

      await entrarA(tester, api);

      expect(find.text('Los precios que ha reportado Don Efraín.'), findsOneWidget);
      expect(find.text('Papa'), findsOneWidget);
      // La hortensia la reportó otra persona.
      expect(find.text('Hortensia'), findsNothing);
    });

    testWidgets('corrige un precio mal digitado', (tester) async {
      final api = ApiFalsa()..sembrarPrecio(1, 1, 4, 1200000, 'SUBE', 'Don Efraín', hoy);

      await entrarA(tester, api);
      expect(find.text('\$1.200.000'), findsOneWidget);

      await tester.tap(find.byKey(const Key('corregir-1')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, '120000');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(find.text('Precio corregido.'), findsOneWidget);
      expect(find.text('\$120.000'), findsOneWidget);
      // Quedó corregido también en el servidor.
      expect(api.precios.single['precio'], 120000);
    });

    testWidgets('borra un precio repetido, después de confirmar', (tester) async {
      final api = ApiFalsa()..sembrarPrecio(1, 1, 4, 120000, 'SUBE', 'Don Efraín', hoy);

      await entrarA(tester, api);

      await tester.tap(find.byKey(const Key('borrar-1')));
      await tester.pumpAndSettle();
      expect(find.text('¿Borrar este precio?'), findsOneWidget);

      // Si se arrepiente, no pasa nada.
      await tester.tap(find.text('No, dejarlo'));
      await tester.pumpAndSettle();
      expect(api.precios, hasLength(1));

      await tester.tap(find.byKey(const Key('borrar-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sí, borrar'));
      await tester.pumpAndSettle();

      expect(find.text('Precio borrado.'), findsOneWidget);
      expect(api.precios, isEmpty);
      expect(find.textContaining('Todavía no ha reportado ningún precio'), findsOneWidget);
    });

    testWidgets('el servidor no deja borrar el precio de otra persona', (tester) async {
      final api = ApiFalsa()..sembrarPrecio(1, 1, 4, 120000, 'IGUAL', 'Luz Marina', hoy, usuarioId: 2);

      await entrarA(tester, api);

      // No sale en "Lo mío", y si se intentara por la API el servidor responde 403.
      expect(find.byKey(const Key('borrar-1')), findsNothing);
      expect(api.precios, hasLength(1));
    });
  });
}
