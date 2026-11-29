/// El resumen de uso que muestra el panel de monitoreo.
///
/// Viene ya contado por el servidor: traerse todos los eventos al navegador para contarlos aquí
/// funcionaría hoy, con pocos datos, y dejaría de funcionar justo cuando el piloto empiece a
/// tener uso de verdad.
class Metricas {
  const Metricas({
    required this.eventos,
    required this.dispositivos,
    required this.conCuenta,
    required this.porTipo,
    required this.productosConsultados,
    required this.productosCompartidos,
    required this.filtrosUsados,
    required this.porDia,
    required this.calificaciones,
    required this.comentarios,
  });

  /// Cuántas acciones se registraron en el periodo.
  final int eventos;

  /// Cuántas instalaciones distintas las hicieron.
  final int dispositivos;

  /// Cuántas de esas acciones venían de alguien con sesión iniciada.
  final int conCuenta;

  final List<Conteo> porTipo;
  final List<Conteo> productosConsultados;
  final List<Conteo> productosCompartidos;
  final List<Conteo> filtrosUsados;
  final List<Conteo> porDia;
  final List<Puntaje> calificaciones;
  final List<Opinion> comentarios;

  static const vacias = Metricas(
    eventos: 0,
    dispositivos: 0,
    conCuenta: 0,
    porTipo: [],
    productosConsultados: [],
    productosCompartidos: [],
    filtrosUsados: [],
    porDia: [],
    calificaciones: [],
    comentarios: [],
  );

  bool get estaVacio => eventos == 0 && calificaciones.isEmpty;

  /// Qué parte de las acciones vino de gente con cuenta, de 0 a 1.
  double get proporcionConCuenta => eventos == 0 ? 0 : conCuenta / eventos;

  /// El promedio de todas las calificaciones, o null si todavía nadie ha calificado.
  double? get promedioGeneral {
    final votos = calificaciones.fold(0, (total, p) => total + p.votos);
    if (votos == 0) return null;
    final suma = calificaciones.fold(0.0, (total, p) => total + p.promedio * p.votos);
    return suma / votos;
  }
}

/// Cuántas veces aparece algo.
class Conteo {
  const Conteo({required this.etiqueta, required this.veces});
  final String etiqueta;
  final int veces;
}

/// Promedio de estrellas de una funcionalidad.
class Puntaje {
  const Puntaje({required this.funcionalidad, required this.promedio, required this.votos});
  final String funcionalidad;
  final double promedio;
  final int votos;
}

/// Un comentario que escribió alguien, con la nota que puso.
class Opinion {
  const Opinion({
    required this.funcionalidad,
    required this.estrellas,
    required this.comentario,
    required this.fecha,
  });
  final String funcionalidad;
  final int estrellas;
  final String comentario;
  final DateTime fecha;
}
