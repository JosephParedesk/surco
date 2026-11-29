import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tablero/dependencias.dart';
import 'package:tablero/domain/model/error_app.dart';
import 'package:tablero/domain/model/registro_precio.dart';
import 'package:tablero/estado/estado_precios.dart';
import 'package:tablero/pruebas/api_falsa.dart';
import 'package:tablero/ui/formatos.dart';

void main() {
  final ahora = DateTime(2026, 9, 28, 10, 30);
  EstadoPrecios estadoDe(ApiFalsa api) => crearEstado(client: api.client, urlApi: 'http://api');

  group('formato', () {
    test('precio con puntos de miles', () {
      expect(formatearPrecio(0), r'$0');
      expect(formatearPrecio(950), r'$950');
      expect(formatearPrecio(38000), r'$38.000');
      expect(formatearPrecio(1250000), r'$1.250.000');
    });

    test('fecha relativa y hora en español', () {
      expect(formatearCuando(DateTime(2026, 9, 28, 7, 55), ahora), 'Hoy, 7:55 a. m.');
      expect(formatearCuando(DateTime(2026, 9, 27, 16, 5), ahora), 'Ayer, 4:05 p. m.');
      expect(formatearCuando(DateTime(2026, 9, 3, 12, 0), ahora), '3 sep, 12:00 p. m.');
      expect(formatearPrecioCorto(38000), r'$38k');
      expect(formatearPrecioCorto(5500), r'$5,5k');
      expect(formatearPrecioCorto(5980), r'$6k');
    });
  });

  group('catálogo y precios (HU-01, HU-08, HU-14)', () {
    test('trae el catálogo y los precios del servidor, con fecha local y tildes intactas', () async {
      final api = ApiFalsa()
        ..sembrarPrecio(1, 1, 4, 95000, 'BAJA', 'Don Jorge', DateTime.utc(2026, 9, 28, 12, 20))
        ..sembrarPrecio(6, 4, 4, 38000, 'IGUAL', 'Don Efraín', DateTime.utc(2026, 9, 28, 12, 0))
        ..sembrarPrecio(99, 1, 4, 1000, 'IGUAL', 'Nadie', DateTime.utc(2026, 9, 28)); // producto desconocido
      final estado = estadoDe(api);

      await estado.actualizar();

      expect(estado.errorCarga, isNull);
      expect(estado.catalogo.productos.map((p) => p.nombre), ['Papa', 'Mazorca', 'Hortensia']);
      expect(estado.registros.map((r) => r.producto.nombre), ['Papa', 'Mazorca']);
      expect(estado.registros.first.tendencia, Tendencia.bajo);
      expect(estado.registros.last.reportadoPor, 'Don Efraín');
      expect(estado.registros.first.fecha, DateTime.utc(2026, 9, 28, 12, 20).toLocal());
      expect(estado.ultimoPorProducto(), hasLength(2));
    });

    test('sin conexión deja un mensaje y no rompe la app', () async {
      final api = ApiFalsa()..sinRed = true;
      final estado = estadoDe(api);

      await estado.actualizar();

      expect(estado.cargando, isFalse);
      expect(estado.errorCarga, contains('No hay conexión'));
      expect(estado.registros, isEmpty);
      expect(estado.catalogo.estaVacio, isTrue);
    });
  });

  group('sesión (HU-05, HU-06)', () {
    test('entrar con datos correctos e incorrectos; limpia los espacios del celular', () async {
      final estado = estadoDe(ApiFalsa());
      expect(await estado.entrar('300 123 4567', 'mala'), 'Número o contraseña incorrectos.');
      expect(estado.usuarioActual, isNull);
      expect(await estado.entrar('300 123 4567', '123456'), isNull);
      expect(estado.usuarioActual?.nombre, 'Don Efraín');
    });

    test('crear cuenta muestra el mensaje del servidor si el celular ya existe', () async {
      final estado = estadoDe(ApiFalsa());
      expect(await estado.registrarCuenta('Ana', '3001234567', '123456', autorizaDatos: true),
          'Ya existe una cuenta con ese celular.');
      expect(await estado.registrarCuenta(' Ana ', '310 111 2233', '123456', autorizaDatos: true), isNull);
      expect(estado.usuarioActual?.nombre, 'Ana');
      expect(estado.usuarioActual?.telefono, '3101112233');
    });
  });

  group('registro de precios (HU-04, HU-08)', () {
    test('sin sesión no se puede registrar', () async {
      final estado = estadoDe(ApiFalsa());
      await estado.actualizar();
      final papa = estado.catalogo.productos.first;

      expect(
        () => estado.guardarPrecio(
            producto: papa, mercado: estado.catalogo.mercados.first, unidad: papa.unidadPorDefecto, precio: 90000),
        throwsA(isA<ErrorApp>()),
      );
    });

    test('envía el token y los id, y el precio queda primero a nombre de quien reporta', () async {
      final api = ApiFalsa();
      final estado = estadoDe(api);
      await estado.actualizar();
      await estado.entrar('3001234567', '123456');
      final hortensia = estado.catalogo.productos.last;

      final r = await estado.guardarPrecio(
          producto: hortensia,
          mercado: estado.catalogo.mercados.last,
          unidad: hortensia.unidadPorDefecto,
          precio: 10000,
          tendencia: Tendencia.subio);

      expect(jsonDecode(api.peticiones.last.body),
          {'productoId': 15, 'mercadoId': 4, 'unidadId': 3, 'precio': 10000, 'tendencia': 'SUBE'});
      expect(api.peticiones.last.headers['Authorization'], 'Bearer token-1');
      expect(r.reportadoPor, 'Don Efraín');
      expect(estado.ultimoPorProducto().first.producto.nombre, 'Hortensia');
    });

    test('lo que registra un celular lo ve otro celular al actualizar', () async {
      final api = ApiFalsa();
      final celularA = estadoDe(api);
      final celularB = estadoDe(api);
      await celularA.actualizar();
      await celularA.entrar('3001234567', '123456');
      final papa = celularA.catalogo.productos.first;
      await celularA.guardarPrecio(
          producto: papa, mercado: celularA.catalogo.mercados.first, unidad: papa.unidadPorDefecto, precio: 90000);

      await celularB.actualizar();

      expect(celularB.registros.single.precio, 90000);
      expect(celularB.registros.single.reportadoPor, 'Don Efraín');
    });

    test('si el servidor rechaza el token, cierra la sesión', () async {
      final api = ApiFalsa();
      final estado = estadoDe(api);
      await estado.actualizar();
      await estado.entrar('3001234567', '123456');
      final papa = estado.catalogo.productos.first;
      api.usuarios.clear(); // el token ya no corresponde a nadie

      await expectLater(
        estado.guardarPrecio(
            producto: papa, mercado: estado.catalogo.mercados.first, unidad: papa.unidadPorDefecto, precio: 90000),
        throwsA(isA<SesionVencidaException>()),
      );
      expect(estado.usuarioActual, isNull);
    });
  });

  group('agregar productos (HU-14)', () {
    test('un productor agrega un producto y queda disponible en el catálogo', () async {
      final api = ApiFalsa();
      final estado = estadoDe(api);
      await estado.actualizar();
      await estado.entrar('3001234567', '123456');
      final frutas = estado.catalogo.categorias.first;

      final creado = await estado.agregarProducto(
        nombre: 'Uchuva',
        categoria: frutas,
        unidadPorDefecto: estado.catalogo.unidades.first,
        emoji: estado.sugerirEmoji('Uchuva', frutas),
      );

      expect(creado.nombre, 'Uchuva');
      expect(creado.emoji, '🍊'); // lo sugirió la palabra conocida "uchuva"
      expect(estado.catalogo.productos.map((p) => p.nombre), contains('Uchuva'));
      expect(api.productos.last['creadoPor'], 1);
    });

    test('si el producto ya existe escrito de otra forma, no se duplica', () async {
      final api = ApiFalsa();
      final estado = estadoDe(api);
      await estado.actualizar();
      await estado.entrar('3001234567', '123456');

      final resultado = await estado.agregarProducto(
        nombre: 'PAPAS',
        categoria: estado.catalogo.categorias.first,
        unidadPorDefecto: estado.catalogo.unidades.first,
        emoji: '🥔',
      );

      expect(resultado.id, 1);
      expect(resultado.nombre, 'Papa');
      expect(estado.catalogo.productos.where((p) => p.nombre == 'PAPAS'), isEmpty);
    });

    test('sin sesión no se puede agregar', () async {
      final estado = estadoDe(ApiFalsa());
      await estado.actualizar();

      expect(
        () => estado.agregarProducto(
            nombre: 'Uchuva',
            categoria: estado.catalogo.categorias.first,
            unidadPorDefecto: estado.catalogo.unidades.first,
            emoji: '🍊'),
        throwsA(isA<ErrorApp>()),
      );
    });
  });
}
