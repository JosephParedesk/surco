import '../model/metricas.dart';
import '../model/sesion.dart';

/// De dónde sale el resumen del panel de monitoreo.
///
/// Está aparte del gateway de monitoreo a propósito: mandar eventos lo hacen los dos clientes,
/// pero consultar el resumen solo lo hace el tablero.
abstract interface class RepositorioMetricas {
  /// @throws SinPermisoException si la cuenta no está marcada como administradora.
  Future<Metricas> consultar({required Sesion sesion, required int dias});
}
