import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tablero/dependencias.dart';
import 'package:tablero/presentation/app.dart';
import 'package:tablero/pruebas/api_falsa.dart';
import 'package:tablero/ui/formatos.dart';

/// Prueba de aceptación del tablero web (HU-10), que es una aplicación aparte de la app móvil.
///
/// La hora es fija y le llega al tablero como su reloj: así el filtro de «el último mes» siempre cae
/// igual y la prueba da lo mismo hoy, a medianoche o dentro de un año.
///
/// El tablero se refresca solo cada 20 segundos; al terminar cada prueba se desmonta la pantalla
/// para que no quede el temporizador vivo.
void main() {
  final hoy = DateTime(2026, 10, 9, 10);
  DateTime hace(int dias) => DateTime(hoy.year, hoy.month, hoy.day).subtract(Duration(days: dias));

  ApiFalsa conPrecios() {
    final api = ApiFalsa();
    api.sembrarPrecio(1, 1, 4, 95000, 'SUBE', 'Don Efraín', hace(1));
    api.sembrarPrecio(1, 4, 4, 80000, 'BAJA', 'Doña Rosa', hace(3));
    api.sembrarPrecio(6, 1, 4, 40000, 'IGUAL', 'Don Efraín', hace(2));
    api.sembrarPrecio(15, 1, 3, 20000, 'IGUAL', 'Doña Rosa', hace(12)); // fuera de la última semana
    return api;
  }

  Future<void> abrirTablero(WidgetTester tester, ApiFalsa api) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(SurcoApp(estado: crearEstado(client: api.client, urlApi: 'http://api', reloj: () => hoy)));
    await tester.pumpAndSettle();
    // El tablero ya no es lo único que se ve: es una pestaña más, hay que entrar a ella.
    await tester.tap(find.text('Tablero'));
    await tester.pumpAndSettle();
  }

  Future<void> abrirFiltros(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('abrir-filtros')));
    await tester.pumpAndSettle();
  }

  /// Baja hasta encontrar algo, en vez de arrastrar una cantidad fija de píxeles: así la prueba no
  /// se daña cada vez que el tablero cambia de alto.
  Future<void> bajarHasta(WidgetTester tester, Finder objetivo) async {
    await tester.scrollUntilVisible(
      objetivo,
      300,
      scrollable: find.descendant(of: find.byKey(const Key('tablero')), matching: find.byType(Scrollable)).first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('el tablero muestra varias gráficas, la tabla y lo que se está registrando', (tester) async {
    await abrirTablero(tester, conPrecios());

    // Arriba: el resumen, el aviso de que se actualiza solo y las primeras gráficas.
    expect(find.textContaining('En vivo'), findsOneWidget);
    expect(find.text('\$87.500'), findsOneWidget); // precio típico de la papa, en la tarjeta de resumen
    expect(find.text('Precio por producto'), findsOneWidget);
    expect(find.text('Reportes por categoría'), findsOneWidget);

    await bajarHasta(tester, find.text('Actividad de los últimos 14 días'));
    expect(find.text('Actividad de los últimos 14 días'), findsOneWidget);
    expect(find.textContaining('cómo ha cambiado'), findsOneWidget);

    await bajarHasta(tester, find.text('Cómo viene el precio'));
    expect(find.textContaining('dónde se paga mejor'), findsOneWidget);

    // Mapa de calor: cada producto en cada mercado.
    await bajarHasta(tester, find.text('Dónde está más barato cada producto'));
    expect(find.text('Dónde está más barato cada producto'), findsOneWidget);

    // La tabla: precio más bajo y más alto con su fecha y su mercado, y de qué cálculo sale el típico.
    await bajarHasta(tester, find.text('Tabla de precios'));
    expect(find.text('Tabla de precios'), findsOneWidget);
    expect(find.text('${formatearDia(hace(3))} · Acopio de la vereda'), findsOneWidget);
    expect(find.text('mediana'), findsWidgets); // con pocos reportes se muestra la mediana
    expect(find.textContaining('personas'), findsWidgets); // cuántas personas distintas reportaron

    // La tabla en vivo, con quién reportó cada precio.
    await bajarHasta(tester, find.text('Lo que se está registrando'));
    expect(find.text('Lo que se está registrando'), findsOneWidget);
    expect(find.text('Doña Rosa'), findsWidgets);

    await tester.pumpWidget(const SizedBox()); // libera el temporizador del tablero
  });

  testWidgets('lo que se está registrando marca «confirmado» el precio que respalda otra persona (HU-11)',
      (tester) async {
    final api = conPrecios()
      // Doña Rosa reporta la papa en la Plaza casi al mismo precio que Don Efraín, un día antes.
      ..sembrarPrecio(1, 1, 4, 97000, 'IGUAL', 'Doña Rosa', hace(2));
    await abrirTablero(tester, api);

    await bajarHasta(tester, find.text('Lo que se está registrando'));

    expect(find.text('confirmado'), findsNWidgets(2)); // el de Don Efraín y el de Doña Rosa

    await tester.pumpWidget(const SizedBox()); // libera el temporizador del tablero
  });

  testWidgets('filtra por categoría: cuál es la flor más cara', (tester) async {
    await abrirTablero(tester, conPrecios());

    await abrirFiltros(tester);
    await tester.tap(find.byKey(const Key('categoria-5'))); // Flores
    await tester.pumpAndSettle();

    expect(find.text('Lo más caro de flores'.toUpperCase()), findsOneWidget);
    expect(find.textContaining('Hortensia'), findsWidgets);
    expect(find.textContaining('Papa'), findsNothing);

    await tester.pumpWidget(const SizedBox()); // libera el temporizador del tablero
  });

  testWidgets('el periodo se puede acotar a la última semana', (tester) async {
    await abrirTablero(tester, conPrecios());

    // La hortensia se reportó hace doce días: al mirar solo la última semana debe desaparecer.
    expect(find.textContaining('Hortensia'), findsWidgets);

    await abrirFiltros(tester);
    await tester.tap(find.byKey(const Key('rango-Última semana')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Hortensia'), findsNothing);
    expect(find.textContaining('Papa'), findsWidgets);

    await tester.tap(find.byKey(const Key('rango-Todo')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Hortensia'), findsWidgets);

    await tester.pumpWidget(const SizedBox()); // libera el temporizador del tablero
  });

  testWidgets('descargar pregunta qué hojas se quieren y dice qué se está viendo', (tester) async {
    await abrirTablero(tester, conPrecios());

    await tester.tap(find.byKey(const Key('abrir-descargar')));
    await tester.pumpAndSettle();

    expect(find.text('¿Qué quiere descargar?'), findsOneWidget);
    // El diálogo repite los filtros puestos, para que nadie se baje un archivo sin saber de qué es.
    expect(find.textContaining('último mes'), findsWidgets);
    for (final hoja in ['resumen', 'historial', 'mercados']) {
      expect(find.byKey(Key('descargar-$hoja')), findsOneWidget);
    }

    // En las pruebas no hay navegador, así que el archivo no se baja; lo que se comprueba es que
    // armarlo no rompa la pantalla.
    await tester.tap(find.byKey(const Key('descargar-historial')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmar-escoger')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('¿Qué quiere descargar?'), findsNothing);

    await tester.pumpWidget(const SizedBox()); // libera el temporizador del tablero
  });

  testWidgets('se puede mandar a imprimir lo que se escoja', (tester) async {
    await abrirTablero(tester, conPrecios());

    await tester.tap(find.byKey(const Key('abrir-imprimir')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('imprimir-tabla')), findsOneWidget);

    await tester.tap(find.byKey(const Key('confirmar-escoger')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox()); // libera el temporizador del tablero
  });

  testWidgets('los filtros nuevos recortan lo que se ve', (tester) async {
    await abrirTablero(tester, conPrecios());

    await abrirFiltros(tester);
    // Por mercado: en el acopio de la vereda solo se reportó la papa de hace tres días.
    await tester.tap(find.byKey(const Key('mercado-4')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Mazorca'), findsNothing);
    await tester.tap(find.byKey(const Key('mercado-4'))); // se vuelve a tocar y se quita
    await tester.pumpAndSettle();
    expect(find.textContaining('Mazorca'), findsWidgets);

    // Por unidad: la hortensia se vende en canastilla, la papa en bulto.
    await tester.tap(find.byKey(const Key('unidad-3')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Papa'), findsNothing);
    expect(find.textContaining('Hortensia'), findsWidgets);

    // Buscando por nombre, aunque se escriba en plural.
    await tester.tap(find.byKey(const Key('unidad-3')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('buscar-producto')), 'papas');
    await tester.pumpAndSettle();
    expect(find.textContaining('Papa'), findsWidgets);
    expect(find.textContaining('Hortensia'), findsNothing);

    // Y se puede volver a empezar.
    await tester.tap(find.text('Quitar filtros'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Hortensia'), findsWidgets);

    await tester.pumpWidget(const SizedBox()); // libera el temporizador del tablero
  });

  testWidgets('la tabla se puede ordenar por otra columna', (tester) async {
    await abrirTablero(tester, conPrecios());

    await abrirFiltros(tester);
    // Por omisión manda el precio: la papa (87.500) va antes que la mazorca (40.000).
    await tester.tap(find.byKey(const Key('orden-nombre')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('orden-nombre')), findsOneWidget);

    await tester.tap(find.byKey(const Key('orden-reportes')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox()); // libera el temporizador del tablero
  });
}
