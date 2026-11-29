import '../../domain/gateways/repositorio_monitoreo.dart';
import '../../domain/model/evento_uso.dart';
import 'cliente_api.dart';

/// Implementa el gateway de monitoreo contra la API REST.
class MonitoreoApi implements RepositorioMonitoreo {
  const MonitoreoApi(this._api);
  final ClienteApi _api;

  @override
  Future<void> enviarEventos(List<EventoUso> eventos,
      {required String dispositivo, String? token}) async {
    if (eventos.isEmpty) return;
    await _api.enviar('POST', '/api/eventos', token: token, body: {
      'dispositivo': dispositivo,
      'origen': 'tablero',
      'eventos': eventos.map((e) => e.enApi).toList(),
    });
  }

  @override
  Future<void> calificar({
    required String dispositivo,
    required String funcionalidad,
    required int estrellas,
    String? comentario,
    String? token,
  }) async {
    await _api.enviar('POST', '/api/calificaciones', token: token, body: {
      'dispositivo': dispositivo,
      'funcionalidad': funcionalidad,
      'estrellas': estrellas,
      if (comentario != null && comentario.trim().isNotEmpty) 'comentario': comentario.trim(),
    });
  }
}
