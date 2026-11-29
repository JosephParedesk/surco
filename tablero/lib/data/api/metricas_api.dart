import '../../domain/gateways/repositorio_metricas.dart';
import '../../domain/model/metricas.dart';
import '../../domain/model/sesion.dart';
import '../mapper/mapeador_metricas.dart';
import 'cliente_api.dart';

/// Implementa el gateway de métricas contra la API REST.
class MetricasApi implements RepositorioMetricas {
  const MetricasApi(this._api);
  final ClienteApi _api;

  @override
  Future<Metricas> consultar({required Sesion sesion, required int dias}) async {
    final data = await _api.enviar('GET', '/api/admin/metricas?dias=$dias', token: sesion.token);
    return MapeadorMetricas.desdeJson(data);
  }
}
