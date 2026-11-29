import '../gateways/repositorio_monitoreo.dart';
import '../model/evento_uso.dart';
import '../model/texto.dart';

/// Acumula lo que la persona hace y lo manda por lotes.
///
/// Por lotes y no de a uno: en el campo la conexión es cara y lenta, y una petición por cada
/// toque gastaría los datos del productor para nada.
///
/// Nada de lo que pase aquí puede romper la aplicación. Si el envío falla, los eventos se quedan
/// esperando; si se llenan, se botan los más viejos. Perder una estadística no es motivo para
/// mostrarle un error a alguien que solo estaba mirando precios.
class RegistrarUso {
  RegistrarUso(
    this._monitoreo, {
    required this.dispositivo,
    DateTime Function()? reloj,
  }) : _ahora = reloj ?? DateTime.now;

  /// Identificador de la instalación. No identifica a la persona: identifica al teléfono.
  final String dispositivo;

  final RepositorioMonitoreo _monitoreo;
  final DateTime Function() _ahora;

  /// Cuántos eventos se juntan antes de mandar sin esperar al reloj.
  static const loteParaEnviar = 20;

  /// Tope de la cola. Es el mismo que acepta el servidor en una petición, así que un lote lleno
  /// cabe entero y no hay que partirlo.
  static const topeEnCola = 50;

  /// Lo que hay que escribir para que la búsqueda cuente. Con una o dos letras todavía no se sabe
  /// qué está buscando la persona.
  static const largoMinimoBusqueda = 3;

  /// Tope del detalle; es lo que acepta la columna del servidor.
  static const largoDetalle = 60;

  final List<EventoUso> _pendientes = [];
  bool _enviando = false;

  /// Solo para las pruebas: lo que está esperando a ser enviado.
  List<EventoUso> get pendientes => List.unmodifiable(_pendientes);

  void anotar(TipoEvento tipo, {int? productoId, int? mercadoId, String? detalle}) {
    final evento = EventoUso(
      tipo: tipo,
      productoId: productoId,
      mercadoId: mercadoId,
      detalle: _recortar(detalle),
      fecha: _ahora(),
    );
    // Un doble toque en el mismo botón no son dos usos de la función.
    final repetido = _pendientes.any((p) =>
        p.tipo == evento.tipo &&
        p.productoId == evento.productoId &&
        p.detalle == evento.detalle &&
        evento.fecha.difference(p.fecha).inSeconds.abs() < 2);
    if (repetido) return;
    _encolar(evento);
  }

  /// Lo que la persona buscó, normalizado.
  ///
  /// Se guarda el término y no solo que hubo una búsqueda, porque lo que se busca y **no** se
  /// encuentra es lo que dice qué productos le faltan al catálogo (HU-14). Nunca se guarda letra
  /// por letra: mientras alguien escribe "papa" llegan "p", "pa", "pap" y "papa", y de esos se
  /// queda únicamente el último, que es lo que de verdad buscó.
  void anotarBusqueda(String texto) {
    final limpio = _recortar(normalizar(texto));
    if (limpio == null || limpio.length < largoMinimoBusqueda) return;
    _pendientes.removeWhere((p) =>
        p.tipo == TipoEvento.buscar &&
        p.detalle != null &&
        (limpio.startsWith(p.detalle!) || p.detalle!.startsWith(limpio)));
    _encolar(EventoUso(tipo: TipoEvento.buscar, detalle: limpio, fecha: _ahora()));
  }

  /// Manda lo que haya en la cola. Si no hay señal, los eventos se quedan para el siguiente turno.
  Future<void> enviar({String? token}) async {
    if (_pendientes.isEmpty || _enviando) return;
    final lote = List<EventoUso>.of(_pendientes);
    _pendientes.clear();
    _enviando = true;
    try {
      await _monitoreo.enviarEventos(lote, dispositivo: dispositivo, token: token);
    } on Object {
      // Medir el uso en el campo es justamente medirlo donde la conexión falla: los eventos
      // vuelven a la cola en vez de perderse al primer intento fallido.
      _pendientes.insertAll(0, lote);
      _podar();
    } finally {
      _enviando = false;
    }
  }

  /// La nota que alguien le puso a una funcionalidad. Devuelve si alcanzó a llegar al servidor.
  Future<bool> calificar({
    required String funcionalidad,
    required int estrellas,
    String? comentario,
    String? token,
  }) async {
    try {
      await _monitoreo.calificar(
        dispositivo: dispositivo,
        funcionalidad: funcionalidad,
        estrellas: estrellas,
        comentario: comentario,
        token: token,
      );
      return true;
    } on Object {
      return false;
    }
  }

  void _encolar(EventoUso evento) {
    _pendientes.add(evento);
    _podar();
  }

  void _podar() {
    if (_pendientes.length > topeEnCola) {
      _pendientes.removeRange(0, _pendientes.length - topeEnCola);
    }
  }

  static String? _recortar(String? texto) {
    if (texto == null) return null;
    final limpio = texto.trim();
    if (limpio.isEmpty) return null;
    return limpio.length <= largoDetalle ? limpio : limpio.substring(0, largoDetalle);
  }
}
