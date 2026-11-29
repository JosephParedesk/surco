import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tablero/dependencias.dart';
import 'package:tablero/domain/gateways/repositorio_monitoreo.dart';
import 'package:tablero/domain/model/evento_uso.dart';
import 'package:tablero/domain/model/metricas.dart';
import 'package:tablero/domain/usecase/pedir_calificacion.dart';
import 'package:tablero/domain/usecase/registrar_uso.dart';
import 'package:tablero/pantalla_monitoreo.dart';
import 'package:tablero/pruebas/api_falsa.dart';

/// Servidor de monitoreo de mentiras, que puede quedarse sin red a voluntad.
class _MonitoreoFalso implements RepositorioMonitoreo {
  final List<List<EventoUso>> lotes = [];
  bool sinRed = false;

  @override
  Future<void> enviarEventos(List<EventoUso> eventos,
      {required String dispositivo, String? token}) async {
    if (sinRed) throw Exception('sin red');
    lotes.add(eventos);
  }

  @override
  Future<void> calificar({
    required String dispositivo,
    required String funcionalidad,
    required int estrellas,
    String? comentario,
    String? token,
  }) async {
    if (sinRed) throw Exception('sin red');
  }
}

final _metricasDePrueba = Metricas(
  eventos: 200,
  dispositivos: 12,
  conCuenta: 50,
  porTipo: [Conteo(etiqueta: 'VER_PRODUCTO', veces: 120)],
  productosConsultados: [
    Conteo(etiqueta: 'Papa', veces: 80),
    Conteo(etiqueta: 'Mora', veces: 40),
  ],
  productosCompartidos: [Conteo(etiqueta: 'Papa', veces: 15)],
  filtrosUsados: [Conteo(etiqueta: 'mercado', veces: 30)],
  porDia: [Conteo(etiqueta: '2026-10-16', veces: 90), Conteo(etiqueta: '2026-10-17', veces: 110)],
  calificaciones: [Puntaje(funcionalidad: 'buscar', promedio: 4.5, votos: 8)],
  comentarios: [
    Opinion(
      funcionalidad: 'buscar',
      estrellas: 3,
      comentario: 'No encontré la uchuva',
      fecha: _fechaFija,
    ),
  ],
);

final _fechaFija = DateTime(2026, 10, 14);

void main() {
  group('lo que la persona busca', () {
    late RegistrarUso uso;
    late DateTime ahora;

    setUp(() {
      ahora = DateTime(2026, 10, 17, 10);
      uso = RegistrarUso(_MonitoreoFalso(), dispositivo: 'abc', reloj: () => ahora);
    });

    test('mientras escribe solo queda el término final', () {
      for (final letra in ['p', 'pa', 'pap', 'papa']) {
        uso.anotarBusqueda(letra);
      }

      expect(uso.pendientes, hasLength(1));
      expect(uso.pendientes.single.detalle, 'papa');
    });

    test('con una o dos letras todavía no se sabe qué busca', () {
      uso.anotarBusqueda('pa');

      expect(uso.pendientes, isEmpty);
    });

    test('se guarda normalizado', () {
      uso.anotarBusqueda('  PAPÁS ');

      expect(uso.pendientes.single.detalle, 'papa');
    });
  });

  group('el envío de eventos', () {
    test('sin señal los eventos se quedan esperando', () async {
      final servidor = _MonitoreoFalso()..sinRed = true;
      final uso = RegistrarUso(servidor, dispositivo: 'abc')..anotar(TipoEvento.abrirApp);

      await uso.enviar();

      expect(uso.pendientes, hasLength(1));
    });

    test('un tablero mucho tiempo sin señal no llena la memoria', () async {
      final uso = RegistrarUso(_MonitoreoFalso()..sinRed = true, dispositivo: 'abc');
      for (var i = 0; i < RegistrarUso.topeEnCola + 20; i++) {
        uso.anotar(TipoEvento.verProducto, productoId: i);
      }

      expect(uso.pendientes, hasLength(RegistrarUso.topeEnCola));
    });
  });

  group('cuándo preguntar por una calificación', () {
    final ahora = DateTime(2026, 10, 17, 10);

    test('no se le pregunta a quien acaba de abrir el tablero por primera vez', () {
      expect(
        PedirCalificacion.queCalificar(
            aperturas: 1, ultimaPregunta: null, ahora: ahora, haySesion: false, semilla: 1),
        isNull,
      );
    });

    test('no se vuelve a preguntar al día siguiente', () {
      expect(
        PedirCalificacion.queCalificar(
            aperturas: 10,
            ultimaPregunta: ahora.subtract(const Duration(days: 1)),
            ahora: ahora,
            haySesion: false,
            semilla: 1),
        isNull,
      );
    });
  });

  group('el panel de monitoreo', () {
    testWidgets('muestra el resumen del periodo', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 2600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final estado = crearEstado(client: ApiFalsa().client, urlApi: 'http://demo')
        ..metricas = _metricasDePrueba;

      await tester.pumpWidget(MaterialApp(home: Scaffold(body: PantallaMonitoreo(estado: estado))));
      await tester.pumpAndSettle();

      expect(find.text('Monitoreo de uso'), findsOneWidget);
      // Los tres números de arriba.
      expect(find.text('200'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('25 %'), findsOneWidget);
      // Las listas, con el nombre del producto y su conteo.
      expect(find.text('Papa'), findsWidgets);
      expect(find.text('80'), findsOneWidget);
      // Los tipos de evento salen en español, no como el enumerado del servidor.
      expect(find.text('Ver el historial de un producto'), findsWidgets);
      expect(find.text('VER_PRODUCTO'), findsNothing);
      // El comentario, tal cual lo escribieron.
      expect(find.text('No encontré la uchuva'), findsOneWidget);
    });

    testWidgets('sin datos lo dice en vez de mostrar ceros', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final estado = crearEstado(client: ApiFalsa().client, urlApi: 'http://demo')
        ..metricas = Metricas.vacias;

      await tester.pumpWidget(MaterialApp(home: Scaffold(body: PantallaMonitoreo(estado: estado))));
      await tester.pumpAndSettle();

      expect(find.textContaining('Todavía no hay uso registrado'), findsOneWidget);
    });
  });

  group('quién entra al panel', () {
    test('sin sesión no hay panel', () async {
      final estado = crearEstado(client: ApiFalsa().client, urlApi: 'http://demo');

      await estado.cargarMetricas();

      expect(estado.esAdmin, isFalse);
      expect(estado.metricas, isNull);
    });

    test('con sesión de administrador llegan las métricas', () async {
      final estado = crearEstado(client: ApiFalsa().client, urlApi: 'http://demo');

      expect(await estado.entrar('3001234567', '123456'), isNull);
      await estado.cargarMetricas();

      expect(estado.esAdmin, isTrue);
      expect(estado.metricas, isNotNull);
    });

    test('una cuenta sin permiso no ve el panel y tampoco un mensaje de error', () async {
      // El servidor de verdad responde 403 a las cuentas que no son administradoras. No se
      // reutiliza ApiFalsa porque una petición ya finalizada no se puede reenviar a otro cliente.
      final cliente = MockClient((peticion) async {
        final json = switch (peticion.url.path) {
          '/api/auth/login' => {
              'token': 'token-1',
              'usuario': {'id': 1, 'nombre': 'Doña Rosa', 'telefono': '3001234567'},
            },
          '/api/admin/metricas' => {'mensaje': 'Esta sección es solo para administradores.'},
          _ => <String, Object?>{},
        };
        return http.Response(
          jsonEncode(json),
          peticion.url.path == '/api/admin/metricas' ? 403 : 200,
          headers: {'content-type': 'application/json'},
        );
      });
      final estado = crearEstado(client: cliente, urlApi: 'http://demo');

      expect(await estado.entrar('3001234567', '123456'), isNull);
      await estado.cargarMetricas();

      expect(estado.esAdmin, isFalse);
      expect(estado.errorMetricas, isNull);
    });
  });
}
