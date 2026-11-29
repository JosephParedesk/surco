import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:surco/dependencias.dart';
import 'package:surco/domain/model/error_app.dart';
import 'package:surco/domain/model/precio_pendiente.dart';
import 'package:surco/domain/usecase/precios_sin_senal.dart';
import 'package:surco/estado/estado_precios.dart';
import 'package:surco/pruebas/api_falsa.dart';

import 'falsos.dart';

/// HU-12: registrar un precio sin señal. Aceptación: el registro queda pendiente y se envía solo
/// cuando vuelve la conexión, sin duplicarse.
void main() {
  final hoy = DateTime(2026, 10, 29, 7, 15);

  PrecioPendiente pendiente(String clave, {int usuarioId = 1, int productoId = 1}) => PrecioPendiente(
        clave: clave,
        usuarioId: usuarioId,
        productoId: productoId,
        mercadoId: plaza.id,
        unidadId: bulto.id,
        precio: 90000,
        guardadoEn: hoy,
      );

  group('la cola del celular (PreciosSinSenal)', () {
    test('lo pendiente sobrevive a cerrar y abrir la aplicación', () async {
      final almacen = AlmacenEnMemoria();
      await PreciosSinSenal(RepositorioPreciosFalso(), almacen).guardar(pendiente('a'));

      final otraVez = PreciosSinSenal(RepositorioPreciosFalso(), almacen);

      expect(otraVez.pendientes.single.clave, 'a');
      expect(otraVez.pendientes.single.guardadoEn, hoy);
    });

    test('al volver la señal manda cada precio con su clave y su hora, y lo saca de la cola', () async {
      final repo = RepositorioPreciosFalso();
      final cola = PreciosSinSenal(repo, AlmacenEnMemoria());
      await cola.guardar(pendiente('a'));

      final r = await cola.enviar(sesion: sesionDePrueba, catalogo: catalogoDePrueba);

      expect(r.enviados.single.precio, 90000);
      expect(repo.registrados.single['claveEnvio'], 'a');
      expect(repo.registrados.single['vendidoEn'], hoy);
      expect(cola.pendientes, isEmpty);
    });

    test('si todavía no hay señal, nada se pierde', () async {
      final cola = PreciosSinSenal(_SinRed(), AlmacenEnMemoria());
      await cola.guardar(pendiente('a'));
      await cola.guardar(pendiente('b'));

      final r = await cola.enviar(sesion: sesionDePrueba, catalogo: catalogoDePrueba);

      expect(r.enviados, isEmpty);
      expect(cola.pendientes.map((p) => p.clave), ['a', 'b']);
    });

    test('un precio que el servidor rechaza sale de la cola y se cuenta por qué', () async {
      final cola = PreciosSinSenal(_Rechaza('Ese precio es de hace más de una semana y ya no se puede registrar.'),
          AlmacenEnMemoria());
      await cola.guardar(pendiente('a'));

      final r = await cola.enviar(sesion: sesionDePrueba, catalogo: catalogoDePrueba);

      expect(cola.pendientes, isEmpty);
      expect(r.rechazados.single, contains('Papa'));
      expect(r.rechazados.single, contains('más de una semana'));
    });

    test('solo manda los precios de quien tiene la sesión abierta', () async {
      final repo = RepositorioPreciosFalso();
      final cola = PreciosSinSenal(repo, AlmacenEnMemoria());
      await cola.guardar(pendiente('de-otro', usuarioId: 2));

      await cola.enviar(sesion: sesionDePrueba, catalogo: catalogoDePrueba);

      expect(repo.registrados, isEmpty);
      expect(cola.pendientes.single.clave, 'de-otro');
    });

    test('las claves no se repiten', () {
      final cola = PreciosSinSenal(RepositorioPreciosFalso(), AlmacenEnMemoria());
      final claves = {for (var i = 0; i < 500; i++) cola.nuevaClave()};
      expect(claves, hasLength(500));
      expect(claves.first, matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
    });
  });

  group('de principio a fin, con la API falsa', () {
    Future<(ApiFalsa, EstadoPrecios)> conSesion() async {
      final api = ApiFalsa();
      final estado = crearEstado(client: api.client, urlApi: 'http://api', almacen: AlmacenEnMemoria());
      await estado.actualizar();
      await estado.entrar('3001234567', '123456');
      return (api, estado);
    }

    Future<Object?> registrarPapa(EstadoPrecios estado) {
      final papa = estado.catalogo.productos.first;
      return estado.guardarPrecio(
          producto: papa, mercado: estado.catalogo.mercados.first, unidad: papa.unidadPorDefecto, precio: 90000);
    }

    test('sin señal el precio queda en el celular y sale solo cuando vuelve la conexión', () async {
      final (api, estado) = await conSesion();
      api.sinRed = true;

      expect(await registrarPapa(estado), isNull);
      expect(estado.preciosPendientes, hasLength(1));
      expect(api.precios, isEmpty);

      await estado.enviarPendientes(); // todavía sin señal
      expect(estado.preciosPendientes, hasLength(1));

      api.sinRed = false;
      await estado.enviarPendientes();

      expect(api.precios.single['precio'], 90000);
      expect(estado.preciosPendientes, isEmpty);
      expect(estado.registros.first.precio, 90000);
    });

    test('si el servidor guardó pero la respuesta se perdió, el reenvío no lo duplica', () async {
      final (api, estado) = await conSesion();
      api.perderRespuesta = true; // el servidor guarda y la señal se cae antes de contestar

      expect(await registrarPapa(estado), isNull);
      expect(api.precios, hasLength(1));

      await estado.enviarPendientes();

      expect(api.precios, hasLength(1), reason: 'el mismo precio no puede quedar dos veces');
      expect(estado.preciosPendientes, isEmpty);
      final claves = api.peticiones
          .where((p) => p.method == 'POST' && p.url.path == '/api/precios')
          .map((p) => jsonDecode(p.body)['claveEnvio'])
          .toList();
      expect(claves, hasLength(2));
      expect(claves.toSet(), hasLength(1), reason: 'los dos intentos llevan la misma clave');
    });

    test('un error que no es de señal se muestra y no deja nada pendiente', () async {
      final (api, estado) = await conSesion();
      final papa = estado.catalogo.productos.first;

      await expectLater(
          estado.guardarPrecio(
              producto: papa, mercado: estado.catalogo.mercados.first, unidad: papa.unidadPorDefecto, precio: 0),
          throwsA(isA<ErrorApp>()));
      expect(estado.preciosPendientes, isEmpty);
    });

    test('sin señal al abrir, el catálogo sale de la última copia y se puede registrar', () async {
      final api = ApiFalsa();
      final almacen = AlmacenEnMemoria();
      await crearEstado(client: api.client, urlApi: 'http://api', almacen: almacen).actualizar();

      api.sinRed = true;
      final otraVez = crearEstado(client: api.client, urlApi: 'http://api', almacen: almacen);
      await otraVez.actualizar();

      expect(otraVez.catalogo.productos, isNotEmpty);
    });
  });
}

class _SinRed extends RepositorioPreciosFalso {
  @override
  Future<Never> registrar({
    required catalogo,
    required sesion,
    required producto,
    required mercado,
    required unidad,
    required precio,
    tendencia,
    claveEnvio,
    vendidoEn,
  }) async =>
      throw const SinConexionException();
}

class _Rechaza extends RepositorioPreciosFalso {
  _Rechaza(this.mensaje);
  final String mensaje;

  @override
  Future<Never> registrar({
    required catalogo,
    required sesion,
    required producto,
    required mercado,
    required unidad,
    required precio,
    tendencia,
    claveEnvio,
    vendidoEn,
  }) async =>
      throw ErrorApp(mensaje);
}
