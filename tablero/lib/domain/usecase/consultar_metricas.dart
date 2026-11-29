import '../gateways/repositorio_metricas.dart';
import '../model/metricas.dart';
import '../model/sesion.dart';

/// Trae el resumen de uso para el panel de monitoreo.
class ConsultarMetricas {
  const ConsultarMetricas(this._metricas);
  final RepositorioMetricas _metricas;

  /// Periodos que ofrece el panel, en días.
  static const periodos = [7, 30, 90];

  Future<Metricas> ejecutar({required Sesion sesion, required int dias}) =>
      _metricas.consultar(sesion: sesion, dias: dias);
}
