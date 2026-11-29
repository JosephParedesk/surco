import 'dart:convert';
import 'dart:math';

import '../gateways/almacen_local.dart';
import '../gateways/repositorio_precios.dart';
import '../model/catalogo.dart';
import '../model/error_app.dart';
import '../model/precio_pendiente.dart';
import '../model/registro_precio.dart';
import '../model/sesion.dart';

/// HU-12: los precios que el productor guarda sin señal y que salen solos cuando vuelve la conexión.
///
/// Lo difícil es que no queden dos veces. Si la señal se cae después de que el servidor guardó el
/// precio pero antes de que llegue la respuesta, el celular cree que no llegó y lo vuelve a mandar.
/// Por eso cada precio lleva una clave que se inventa una sola vez y viaja igual en todos los
/// intentos: con una clave que ya conoce, el servidor devuelve el precio que tenía en vez de
/// guardar otro.
class PreciosSinSenal {
  PreciosSinSenal(this._precios, this._almacen, {Random? azar}) : _azar = azar ?? Random.secure();

  static const _llave = 'precios_sin_senal';

  final RepositorioPrecios _precios;
  final AlmacenLocal _almacen;
  final Random _azar;
  bool _enviando = false;

  /// En el orden en que se guardaron.
  List<PrecioPendiente> get pendientes {
    final texto = _almacen.leer(_llave);
    if (texto == null) return const [];
    return [
      for (final p in jsonDecode(texto) as List<dynamic>) PrecioPendiente.desdeJson(p as Map<String, dynamic>),
    ];
  }

  /// Un UUID versión 4: es lo que espera la columna del servidor y no se repite entre celulares.
  String nuevaClave() {
    final b = List<int>.generate(16, (_) => _azar.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  Future<void> guardar(PrecioPendiente precio) =>
      _escribir([...pendientes.where((p) => p.clave != precio.clave), precio]);

  /// Manda, en orden, los pendientes de quien tiene la sesión abierta.
  ///
  /// Si sigue sin señal se detiene y no pierde nada. Lo que el servidor rechaza (un producto que ya
  /// no existe, un precio de hace más de una semana) sale de la cola, porque no va a pasar nunca, y
  /// se devuelve con el motivo para contárselo al productor.
  Future<({List<RegistroPrecio> enviados, List<String> rechazados})> enviar({
    required Sesion sesion,
    required Catalogo catalogo,
  }) async {
    final enviados = <RegistroPrecio>[];
    final rechazados = <String>[];
    if (_enviando) return (enviados: enviados, rechazados: rechazados);
    _enviando = true;
    try {
      for (final p in pendientes.where((p) => p.usuarioId == sesion.usuario.id)) {
        final producto = catalogo.productoPorId(p.productoId);
        final mercado = catalogo.mercadoPorId(p.mercadoId);
        final unidad = catalogo.unidadPorId(p.unidadId);
        if (producto == null || mercado == null || unidad == null) {
          rechazados.add('un precio de un producto o mercado que ya no está en la lista');
          await _quitar(p);
          continue;
        }
        try {
          enviados.add(await _precios.registrar(
            catalogo: catalogo,
            sesion: sesion,
            producto: producto,
            mercado: mercado,
            unidad: unidad,
            precio: p.precio,
            tendencia: p.tendencia,
            claveEnvio: p.clave,
            vendidoEn: p.guardadoEn,
          ));
          await _quitar(p);
        } on SinConexionException {
          break;
        } on SesionVencidaException {
          rethrow;
        } on ErrorApp catch (e) {
          rechazados.add('${producto.nombre}: ${e.message}');
          await _quitar(p);
        }
      }
    } finally {
      _enviando = false;
    }
    return (enviados: enviados, rechazados: rechazados);
  }

  Future<void> _quitar(PrecioPendiente precio) =>
      _escribir(pendientes.where((p) => p.clave != precio.clave).toList());

  Future<void> _escribir(List<PrecioPendiente> lista) =>
      _almacen.guardar(_llave, jsonEncode([for (final p in lista) p.aJson()]));
}
