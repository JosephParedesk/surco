import '../model/evento_uso.dart';

/// A dónde se mandan los eventos de uso y las calificaciones.
abstract interface class RepositorioMonitoreo {
  /// [token] va solo cuando hay sesión: el servidor decide con él quién lo hizo. Sin sesión el
  /// evento queda anónimo, que es el caso normal porque consultar precios no exige cuenta.
  Future<void> enviarEventos(List<EventoUso> eventos, {required String dispositivo, String? token});

  Future<void> calificar({
    required String dispositivo,
    required String funcionalidad,
    required int estrellas,
    String? comentario,
    String? token,
  });
}
