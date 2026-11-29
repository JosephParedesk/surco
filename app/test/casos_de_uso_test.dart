import 'package:flutter_test/flutter_test.dart';
import 'package:surco/domain/model/error_app.dart';
import 'package:surco/domain/model/producto.dart';
import 'package:surco/domain/model/registro_precio.dart';
import 'package:surco/domain/model/sesion.dart';
import 'package:surco/domain/model/usuario.dart';
import 'package:surco/domain/usecase/consultar_catalogo.dart';
import 'package:surco/domain/usecase/consultar_precios.dart';
import 'package:surco/domain/usecase/crear_cuenta.dart';
import 'package:surco/domain/usecase/crear_producto.dart';
import 'package:surco/domain/usecase/iniciar_sesion.dart';
import 'package:surco/domain/usecase/registrar_precio.dart';

import 'falsos.dart';

/// Pruebas de los casos de uso del dominio: sin red, sin Flutter, con gateways falsos.
void main() {
  const sesion = Sesion(token: 'token-1', usuario: Usuario(id: 7, nombre: 'Don Efraín', telefono: '3001234567'));

  RegistroPrecio registro(int id, Producto producto, int precio, DateTime fecha) => RegistroPrecio(
        id: id,
        producto: producto,
        mercado: plaza,
        unidad: bulto,
        precio: precio,
        tendencia: Tendencia.igual,
        reportadoPor: 'Don Jorge',
        fecha: fecha,
      );

  group('ConsultarPrecios (HU-01, HU-03)', () {
    final precios = [
      registro(3, papa, 95000, DateTime(2026, 9, 28, 9)),
      registro(2, mora, 38000, DateTime(2026, 9, 28, 8)),
      registro(1, papa, 98000, DateTime(2026, 9, 27, 7)),
    ];

    test('pide los precios al gateway', () async {
      expect(await ConsultarPrecios(RepositorioPreciosFalso(precios)).ejecutar(catalogoDePrueba), precios);
    });

    test('deja un solo precio por producto, el más reciente', () {
      expect(ConsultarPrecios.ultimoPorProducto(precios).map((r) => r.id), [3, 2]);
    });

    test('el historial de un producto trae solo ese producto', () {
      expect(ConsultarPrecios.historialDe(precios, papa).map((r) => r.id), [3, 1]);
    });
  });

  group('RegistrarPrecio (HU-04)', () {
    test('sin sesión no registra nada', () async {
      final gateway = RepositorioPreciosFalso();
      await expectLater(
        RegistrarPrecio(gateway).ejecutar(
            sesion: null, catalogo: catalogoDePrueba, producto: papa, mercado: plaza, unidad: bulto, precio: 90000),
        throwsA(isA<ErrorApp>()),
      );
      expect(gateway.registrados, isEmpty);
    });

    test('precio en cero o negativo se rechaza antes de llamar al servidor', () async {
      final gateway = RepositorioPreciosFalso();
      await expectLater(
        RegistrarPrecio(gateway).ejecutar(
            sesion: sesion, catalogo: catalogoDePrueba, producto: papa, mercado: plaza, unidad: bulto, precio: 0),
        throwsA(isA<ErrorApp>()),
      );
      expect(gateway.registrados, isEmpty);
    });

    test('con sesión envía los datos y el token', () async {
      final gateway = RepositorioPreciosFalso();

      final creado = await RegistrarPrecio(gateway).ejecutar(
          sesion: sesion, catalogo: catalogoDePrueba, producto: papa, mercado: plaza, unidad: bulto,
          precio: 90000, tendencia: Tendencia.bajo);

      expect(gateway.registrados.single, {
        'token': 'token-1',
        'producto': papa,
        'mercado': plaza,
        'unidad': bulto,
        'precio': 90000,
        'tendencia': Tendencia.bajo,
        'claveEnvio': null,
        'vendidoEn': null,
      });
      expect(creado.reportadoPor, 'Don Efraín');
    });
  });

  group('Sesión (HU-05, HU-06)', () {
    test('iniciar sesión limpia espacios y guiones del celular', () async {
      final gateway = RepositorioSesionesFalso();

      final abierta = await IniciarSesion(gateway).ejecutar('300 123-4567', 'secreta1');

      expect(gateway.llamadas.single, ['login', '3001234567', 'secreta1']);
      expect(abierta.token, 'token-1');
    });

    test('crear cuenta quita los espacios del nombre y del celular', () async {
      final gateway = RepositorioSesionesFalso();

      await CrearCuenta(gateway).ejecutar('  Ana María  ', '310 111 2233', 'secreta1',
          autorizaDatos: true);

      expect(gateway.llamadas.single, ['registro', 'Ana María', '3101112233', 'secreta1']);
    });
  });

  group('Catálogo de la comunidad (HU-14)', () {
    test('consultar catálogo pide los productos al servidor', () async {
      expect(await ConsultarCatalogo(RepositorioCatalogoFalso()).ejecutar(), catalogoDePrueba);
    });

    test('sugiere el emoji del producto por su nombre y cae en el de la categoría', () {
      expect(CrearProducto.sugerencia('Papa criolla', catalogoDePrueba, tuberculos), '🥔');
      expect(CrearProducto.sugerencia('Quinua', catalogoDePrueba, frutas), '🍓');
    });

    test('sin sesión no se puede agregar un producto', () async {
      final gateway = RepositorioCatalogoFalso();
      await expectLater(
        CrearProducto(gateway).ejecutar(
            catalogo: catalogoDePrueba, sesion: null, nombre: 'Uchuva', categoria: frutas, unidadPorDefecto: canastilla, emoji: '🍊'),
        throwsA(isA<ErrorApp>()),
      );
      expect(gateway.creados, isEmpty);
    });

    test('rechaza nombres de menos de tres letras sin llamar al servidor', () async {
      final gateway = RepositorioCatalogoFalso();
      await expectLater(
        CrearProducto(gateway).ejecutar(
            catalogo: catalogoDePrueba, sesion: sesion, nombre: 'aa', categoria: frutas, unidadPorDefecto: canastilla, emoji: '🍊'),
        throwsA(isA<ErrorApp>()),
      );
      expect(gateway.creados, isEmpty);
    });

    test('con sesión envía el nombre sin espacios, la categoría, la unidad y el emoji', () async {
      final gateway = RepositorioCatalogoFalso();

      final creado = await CrearProducto(gateway).ejecutar(
          catalogo: catalogoDePrueba, sesion: sesion, nombre: '  Uchuva ', categoria: frutas, unidadPorDefecto: canastilla, emoji: '🍊');

      expect(gateway.creados.single, {
        'token': 'token-1',
        'nombre': 'Uchuva',
        'categoria': frutas,
        'unidad': canastilla,
        'emoji': '🍊',
      });
      expect(creado.nombre, 'Uchuva');
    });
  });
}
