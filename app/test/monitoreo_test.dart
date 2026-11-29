import 'package:flutter_test/flutter_test.dart';
import 'package:surco/domain/gateways/repositorio_monitoreo.dart';
import 'package:surco/domain/model/evento_uso.dart';
import 'package:surco/domain/usecase/pedir_calificacion.dart';
import 'package:surco/domain/usecase/registrar_uso.dart';

/// Servidor de monitoreo de mentiras, que puede quedarse sin red a voluntad.
class _MonitoreoFalso implements RepositorioMonitoreo {
  final List<List<EventoUso>> lotes = [];
  final List<Map<String, Object?>> notas = [];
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
    notas.add({'funcionalidad': funcionalidad, 'estrellas': estrellas, 'comentario': comentario});
  }
}

void main() {
  late _MonitoreoFalso servidor;
  late DateTime ahora;
  late RegistrarUso uso;

  setUp(() {
    servidor = _MonitoreoFalso();
    ahora = DateTime(2026, 10, 17, 10);
    uso = RegistrarUso(servidor, dispositivo: 'abc-123', reloj: () => ahora);
  });

  group('lo que la persona busca', () {
    test('mientras escribe solo queda el término final', () {
      for (final letra in ['p', 'pa', 'pap', 'papa']) {
        uso.anotarBusqueda(letra);
      }

      expect(uso.pendientes, hasLength(1));
      expect(uso.pendientes.single.detalle, 'papa');
    });

    test('dos búsquedas distintas sí son dos eventos', () {
      uso.anotarBusqueda('papa');
      uso.anotarBusqueda('tomate');

      expect(uso.pendientes.map((e) => e.detalle), ['papa', 'tomate']);
    });

    test('borrar letras tampoco deja el término a medias', () {
      uso.anotarBusqueda('tomate');
      uso.anotarBusqueda('toma');

      expect(uso.pendientes, hasLength(1));
      expect(uso.pendientes.single.detalle, 'toma');
    });

    test('con una o dos letras todavía no se sabe qué busca', () {
      uso.anotarBusqueda('pa');

      expect(uso.pendientes, isEmpty);
    });

    test('se guarda normalizado: sin tildes, en minúscula y en singular', () {
      uso.anotarBusqueda('  PAPÁS ');

      expect(uso.pendientes.single.detalle, 'papa');
    });
  });

  group('lo que la persona hace', () {
    test('un doble toque en el mismo botón no son dos usos', () {
      uso.anotar(TipoEvento.compartir, productoId: 1);
      uso.anotar(TipoEvento.compartir, productoId: 1);

      expect(uso.pendientes, hasLength(1));
    });

    test('compartir dos productos distintos sí son dos usos', () {
      uso.anotar(TipoEvento.compartir, productoId: 1);
      uso.anotar(TipoEvento.compartir, productoId: 2);

      expect(uso.pendientes, hasLength(2));
    });

    test('el mismo botón un rato después sí cuenta otra vez', () {
      uso.anotar(TipoEvento.compartir, productoId: 1);
      ahora = ahora.add(const Duration(seconds: 30));
      uso.anotar(TipoEvento.compartir, productoId: 1);

      expect(uso.pendientes, hasLength(2));
    });
  });

  group('el envío', () {
    test('manda lo acumulado y deja la cola vacía', () async {
      uso.anotar(TipoEvento.abrirApp);
      uso.anotar(TipoEvento.verProducto, productoId: 7);

      await uso.enviar();

      expect(servidor.lotes.single, hasLength(2));
      expect(uso.pendientes, isEmpty);
    });

    test('sin señal los eventos se quedan esperando, no se pierden', () async {
      servidor.sinRed = true;
      uso.anotar(TipoEvento.abrirApp);

      await uso.enviar();

      expect(servidor.lotes, isEmpty);
      expect(uso.pendientes, hasLength(1));
    });

    test('cuando vuelve la señal se manda lo que había quedado', () async {
      servidor.sinRed = true;
      uso.anotar(TipoEvento.abrirApp);
      await uso.enviar();

      servidor.sinRed = false;
      await uso.enviar();

      expect(servidor.lotes.single, hasLength(1));
      expect(uso.pendientes, isEmpty);
    });

    test('un celular mucho tiempo sin señal no llena la memoria', () async {
      servidor.sinRed = true;
      for (var i = 0; i < RegistrarUso.topeEnCola + 40; i++) {
        ahora = ahora.add(const Duration(seconds: 5));
        uso.anotar(TipoEvento.verProducto, productoId: i);
      }

      expect(uso.pendientes, hasLength(RegistrarUso.topeEnCola));
      // Se botan los más viejos: lo último que hizo la persona es lo que más interesa.
      expect(uso.pendientes.last.productoId, RegistrarUso.topeEnCola + 39);
    });

    test('sin nada acumulado no sale ninguna petición', () async {
      await uso.enviar();

      expect(servidor.lotes, isEmpty);
    });

    test('una calificación que no llega al servidor lo dice', () async {
      servidor.sinRed = true;

      expect(await uso.calificar(funcionalidad: 'buscar', estrellas: 4), isFalse);
    });

    test('una calificación que llega queda registrada', () async {
      expect(
        await uso.calificar(funcionalidad: 'buscar', estrellas: 4, comentario: 'Muy fácil'),
        isTrue,
      );
      expect(servidor.notas.single['estrellas'], 4);
    });
  });

  group('cuándo preguntar por una calificación', () {
    ({String clave, String texto})? preguntar({
      int aperturas = 10,
      DateTime? ultima,
      bool haySesion = false,
    }) =>
        PedirCalificacion.queCalificar(
          aperturas: aperturas,
          ultimaPregunta: ultima,
          ahora: ahora,
          haySesion: haySesion,
          semilla: 1,
        );

    test('no se le pregunta a quien acaba de instalar la aplicación', () {
      expect(preguntar(aperturas: PedirCalificacion.aperturasMinimas - 1), isNull);
    });

    test('se pregunta cuando ya la ha usado unas cuantas veces', () {
      expect(preguntar(aperturas: PedirCalificacion.aperturasMinimas), isNotNull);
    });

    test('no se vuelve a preguntar al día siguiente', () {
      expect(preguntar(ultima: ahora.subtract(const Duration(days: 1))), isNull);
    });

    test('se vuelve a preguntar cuando pasa el plazo', () {
      final plazo = const Duration(days: PedirCalificacion.diasEntrePreguntas);
      expect(preguntar(ultima: ahora.subtract(plazo)), isNotNull);
    });

    test('sin cuenta no se pregunta por algo que no pudo hacer', () {
      // Se recorren muchas semillas porque la funcionalidad se escoge al azar.
      for (var semilla = 0; semilla < 60; semilla++) {
        final cual = PedirCalificacion.queCalificar(
          aperturas: 10,
          ultimaPregunta: null,
          ahora: ahora,
          haySesion: false,
          semilla: semilla,
        );
        expect(PedirCalificacion.conCuenta.containsKey(cual!.clave), isFalse,
            reason: 'preguntó por "${cual.clave}" a alguien sin sesión');
      }
    });

    test('con cuenta también se pregunta por lo que solo hace un productor', () {
      final claves = {
        for (var semilla = 0; semilla < 60; semilla++)
          PedirCalificacion.queCalificar(
            aperturas: 10,
            ultimaPregunta: null,
            ahora: ahora,
            haySesion: true,
            semilla: semilla,
          )!.clave,
      };
      expect(claves.any(PedirCalificacion.conCuenta.containsKey), isTrue);
    });
  });
}
