import 'package:surco/domain/gateways/almacen_local.dart';
import 'package:surco/domain/gateways/avisos_de_precio.dart';
import 'package:surco/domain/gateways/repositorio_catalogo.dart';
import 'package:surco/domain/gateways/repositorio_precios.dart';
import 'package:surco/domain/gateways/repositorio_sesiones.dart';
import 'package:surco/domain/model/catalogo.dart';
import 'package:surco/domain/model/producto.dart';
import 'package:surco/domain/model/registro_precio.dart';
import 'package:surco/domain/model/sesion.dart';
import 'package:surco/domain/model/usuario.dart';

/// Catálogo pequeño para las pruebas del dominio.
const tuberculos = Categoria(id: 1, nombre: 'Tubérculos', emoji: '🥔');
const frutas = Categoria(id: 2, nombre: 'Frutas', emoji: '🍓');
const bulto = Unidad(id: 4, singular: 'bulto', plural: 'bultos', emoji: '🛍️');
const canastilla = Unidad(id: 3, singular: 'canastilla', plural: 'canastillas', emoji: '🧺');
const plaza = Mercado(id: 1, nombre: 'Plaza de Mercado de Valle Alto');
const papa = Producto(id: 1, nombre: 'Papa', emoji: '🥔', categoria: tuberculos, unidadPorDefecto: bulto);
const mora = Producto(id: 7, nombre: 'Mora', emoji: '🫐', categoria: frutas, unidadPorDefecto: canastilla);

const catalogoDePrueba = Catalogo(
  categorias: [tuberculos, frutas],
  unidades: [canastilla, bulto],
  mercados: [plaza],
  productos: [papa, mora],
  palabrasEmoji: {'papa': '🥔', 'mora': '🫐', 'mazorca': '🌽'},
);

/// Sesión abierta de Don Efraín (usuario 1), para las pruebas que necesitan autor.
const sesionDePrueba =
    Sesion(token: 'token-1', usuario: Usuario(id: 1, nombre: 'Don Efraín', telefono: '3001234567'));

/// Gateways falsos en memoria: los casos de uso se prueban sin red ni Flutter.
class RepositorioPreciosFalso implements RepositorioPrecios {
  RepositorioPreciosFalso([this.registros = const []]);
  final List<RegistroPrecio> registros;
  final List<Map<String, Object?>> registrados = [];
  final List<Map<String, Object?>> corregidos = [];
  final List<int> borrados = [];

  @override
  Future<RegistroPrecio> corregir({
    required Catalogo catalogo,
    required Sesion sesion,
    required int id,
    required int precio,
    Tendencia? tendencia,
  }) async {
    corregidos.add({'id': id, 'precio': precio, 'tendencia': tendencia});
    final anterior = registros.firstWhere((r) => r.id == id);
    return RegistroPrecio(
      id: anterior.id,
      producto: anterior.producto,
      mercado: anterior.mercado,
      unidad: anterior.unidad,
      precio: precio,
      tendencia: tendencia ?? anterior.tendencia,
      reportadoPor: anterior.reportadoPor,
      fecha: anterior.fecha,
      usuarioId: anterior.usuarioId,
    );
  }

  @override
  Future<void> borrar({required Sesion sesion, required int id}) async => borrados.add(id);

  @override
  Future<List<RegistroPrecio>> ultimos(Catalogo catalogo) async => registros;

  @override
  Future<RegistroPrecio> registrar({
    required Catalogo catalogo,
    required Sesion sesion,
    required Producto producto,
    required Mercado mercado,
    required Unidad unidad,
    required int precio,
    Tendencia? tendencia,
    String? claveEnvio,
    DateTime? vendidoEn,
  }) async {
    registrados.add({
      'token': sesion.token,
      'producto': producto,
      'mercado': mercado,
      'unidad': unidad,
      'precio': precio,
      'tendencia': tendencia,
      'claveEnvio': claveEnvio,
      'vendidoEn': vendidoEn,
    });
    return RegistroPrecio(
      id: registrados.length,
      producto: producto,
      mercado: mercado,
      unidad: unidad,
      precio: precio,
      tendencia: tendencia ?? Tendencia.igual,
      reportadoPor: sesion.usuario.nombre,
      fecha: DateTime(2026, 9, 28, 8, 0),
    );
  }
}

class RepositorioSesionesFalso implements RepositorioSesiones {
  final List<List<String>> llamadas = [];

  @override
  Future<Sesion> iniciarSesion(String telefono, String clave) async {
    llamadas.add(['login', telefono, clave]);
    return Sesion(token: 'token-1', usuario: Usuario(id: 1, nombre: 'Don Efraín', telefono: telefono));
  }

  @override
  Future<Sesion> crearCuenta(String nombre, String telefono, String clave,
      {required bool autorizaDatos}) async {
    llamadas.add(['registro', nombre, telefono, clave]);
    return Sesion(token: 'token-2', usuario: Usuario(id: 2, nombre: nombre, telefono: telefono));
  }
}

class RepositorioCatalogoFalso implements RepositorioCatalogo {
  RepositorioCatalogoFalso([this.catalogo = catalogoDePrueba]);
  final Catalogo catalogo;
  final List<Map<String, Object?>> creados = [];

  @override
  Future<Catalogo> consultar() async => catalogo;

  @override
  Future<Producto> crearProducto({
    required Catalogo catalogo,
    required Sesion sesion,
    required String nombre,
    required Categoria categoria,
    required Unidad unidadPorDefecto,
    required String emoji,
  }) async {
    creados.add({'token': sesion.token, 'nombre': nombre, 'categoria': categoria, 'unidad': unidadPorDefecto, 'emoji': emoji});
    return Producto(
      id: 100 + creados.length,
      nombre: nombre,
      emoji: emoji,
      categoria: categoria,
      unidadPorDefecto: unidadPorDefecto,
    );
  }
}

/// Almacenamiento del celular en memoria, para probar los ajustes sin plugins.
class AlmacenEnMemoria implements AlmacenLocal {
  AlmacenEnMemoria([Map<String, String>? inicial]) : valores = {...?inicial};
  final Map<String, String> valores;

  @override
  String? leer(String clave) => valores[clave];

  @override
  Future<void> guardar(String clave, String valor) async => valores[clave] = valor;
}

/// Avisos de precio que no salen del computador: en las pruebas no se habla con Google.
class AvisosFalsos implements AvisosDePrecio {
  final List<String> seguidos = [];
  final List<String> dejados = [];
  int permisosPedidos = 0;

  @override
  Future<bool> pedirPermiso() async {
    permisosPedidos++;
    return true;
  }

  @override
  Future<void> seguir(int productoId) async => seguidos.add(AvisosDePrecio.temaDe(productoId));

  @override
  Future<void> dejarDeSeguir(int productoId) async =>
      dejados.add(AvisosDePrecio.temaDe(productoId));
}
