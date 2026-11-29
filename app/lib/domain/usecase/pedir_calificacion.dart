import 'dart:math';

/// Decide cuándo preguntarle a la persona qué le pareció una funcionalidad, y cuál preguntarle.
///
/// Las reglas están aquí y no en la pantalla para poder probarlas sin Flutter: una ventana que
/// aparece demasiado seguido es la forma más rápida de que alguien desinstale la aplicación.
class PedirCalificacion {
  const PedirCalificacion._();

  /// Cuánto se espera entre una pregunta y la siguiente.
  static const diasEntrePreguntas = 7;

  /// Cuántas veces tiene que haber abierto la aplicación antes de la primera pregunta. Preguntarle
  /// a alguien que acaba de instalarla no mide nada: todavía no ha usado nada que calificar.
  static const aperturasMinimas = 3;

  /// Lo que cualquiera puede haber usado, con o sin cuenta.
  static const abiertas = <String, String>{
    'consultar_precios': 'ver los precios de hoy',
    'buscar': 'buscar un producto',
    'historial': 'ver el historial de un producto',
    'facilidad': 'lo fácil que es usar la aplicación',
  };

  /// Lo que solo tiene sentido preguntarle a quien tiene cuenta: sin sesión no pudo hacerlo.
  static const conCuenta = <String, String>{
    'registrar_precio': 'registrar un precio',
    'compartir': 'compartir un precio por WhatsApp',
    'mis_productos': 'marcar los productos que usted cultiva',
  };

  /// Qué preguntar ahora, o null si todavía no es momento.
  ///
  /// [semilla] hace que la escogencia se pueda probar; en la aplicación se pasa la hora.
  static ({String clave, String texto})? queCalificar({
    required int aperturas,
    required DateTime? ultimaPregunta,
    required DateTime ahora,
    required bool haySesion,
    required int semilla,
  }) {
    if (aperturas < aperturasMinimas) return null;
    if (ultimaPregunta != null &&
        ahora.difference(ultimaPregunta).inDays < diasEntrePreguntas) {
      return null;
    }
    final posibles = {...abiertas, if (haySesion) ...conCuenta}.entries.toList();
    final escogida = posibles[Random(semilla).nextInt(posibles.length)];
    return (clave: escogida.key, texto: escogida.value);
  }
}
