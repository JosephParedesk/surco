/// Lo que una persona hace en la aplicación, para el panel de monitoreo.
///
/// El nombre que viaja a la API está escrito aquí y no se deduce del nombre de la constante: si
/// alguien renombra un valor de Dart, el servidor sigue recibiendo el mismo texto y las
/// estadísticas viejas no se parten en dos.
enum TipoEvento {
  abrirApp('ABRIR_APP'),
  verProducto('VER_PRODUCTO'),
  buscar('BUSCAR'),
  filtrar('FILTRAR'),
  compartir('COMPARTIR'),
  registrarPrecio('REGISTRAR_PRECIO'),
  corregirPrecio('CORREGIR_PRECIO'),
  borrarPrecio('BORRAR_PRECIO'),
  crearProducto('CREAR_PRODUCTO'),
  seguirProducto('SEGUIR_PRODUCTO'),
  abrirAyuda('ABRIR_AYUDA'),
  abrirWhatsapp('ABRIR_WHATSAPP'),
  iniciarSesion('INICIAR_SESION'),
  crearCuenta('CREAR_CUENTA'),
  descargarInforme('DESCARGAR_INFORME');

  const TipoEvento(this.enApi);

  /// Cómo se llama este tipo en la API. Debe coincidir con el enumerado TipoEvento del servidor.
  final String enApi;
}

/// Una acción registrada, todavía sin mandar.
class EventoUso {
  const EventoUso({
    required this.tipo,
    required this.fecha,
    this.productoId,
    this.mercadoId,
    this.detalle,
  });

  final TipoEvento tipo;
  final DateTime fecha;
  final int? productoId;
  final int? mercadoId;

  /// Texto corto que da contexto según el tipo: qué filtro se aplicó, qué se buscó.
  final String? detalle;

  Map<String, Object?> get enApi => {
        'tipo': tipo.enApi,
        if (productoId != null) 'productoId': productoId,
        if (mercadoId != null) 'mercadoId': mercadoId,
        if (detalle != null) 'detalle': detalle,
        'fecha': fecha.toUtc().toIso8601String(),
      };
}
