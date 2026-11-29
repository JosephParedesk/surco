import '../../domain/gateways/repositorio_precios.dart';
import '../../domain/model/catalogo.dart';
import '../../domain/model/producto.dart';
import '../../domain/model/registro_precio.dart';
import '../../domain/model/sesion.dart';
import '../mapper/mapeador_precios.dart';
import 'cliente_api.dart';

/// Implementa el gateway de precios contra la API REST.
class PreciosApi implements RepositorioPrecios {
  const PreciosApi(this._api);
  final ClienteApi _api;

  @override
  Future<List<RegistroPrecio>> ultimos(Catalogo catalogo) async {
    final data = await _api.enviar('GET', '/api/precios') as List<dynamic>;
    return data.map((p) => MapeadorPrecios.desdeJson(p, catalogo)).nonNulls.toList();
  }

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
    final data = await _api.enviar('POST', '/api/precios', token: sesion.token, body: {
      'productoId': producto.id,
      'mercadoId': mercado.id,
      'unidadId': unidad.id,
      'precio': precio,
      'tendencia': MapeadorPrecios.tendenciaApi(tendencia),
      'claveEnvio': ?claveEnvio,
      'vendidoEn': ?vendidoEn?.toUtc().toIso8601String(),
    });
    return MapeadorPrecios.desdeJson(data, catalogo)!;
  }

  @override
  Future<RegistroPrecio> corregir({
    required Catalogo catalogo,
    required Sesion sesion,
    required int id,
    required int precio,
    Tendencia? tendencia,
  }) async {
    final data = await _api.enviar('PUT', '/api/precios/$id', token: sesion.token, body: {
      'precio': precio,
      'tendencia': MapeadorPrecios.tendenciaApi(tendencia),
    });
    return MapeadorPrecios.desdeJson(data, catalogo)!;
  }

  @override
  Future<void> borrar({required Sesion sesion, required int id}) =>
      _api.enviar('DELETE', '/api/precios/$id', token: sesion.token);
}
