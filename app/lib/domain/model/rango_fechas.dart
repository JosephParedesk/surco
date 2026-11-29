/// Periodo que se está mirando en el tablero (HU-10).
///
/// Los precios viejos no sirven para decidir hoy, así que todo el tablero se puede acotar a una
/// semana, a un mes o a un rango escogido a mano.
class RangoFechas {
  const RangoFechas({this.desde, this.hasta, required this.nombre});

  /// Primer día incluido; `null` significa "desde el principio".
  final DateTime? desde;

  /// Último día incluido (el día completo); `null` significa "hasta hoy".
  final DateTime? hasta;

  /// Cómo se llama el periodo en la pantalla: "Última semana", "Del 3 al 18 de septiembre"...
  final String nombre;

  static const todo = RangoFechas(nombre: 'Todo');

  factory RangoFechas.ultimosDias(int dias, DateTime ahora, {required String nombre}) {
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    return RangoFechas(desde: hoy.subtract(Duration(days: dias - 1)), nombre: nombre);
  }

  factory RangoFechas.ultimaSemana(DateTime ahora) =>
      RangoFechas.ultimosDias(7, ahora, nombre: 'Última semana');

  factory RangoFechas.ultimoMes(DateTime ahora) =>
      RangoFechas.ultimosDias(30, ahora, nombre: 'Último mes');

  factory RangoFechas.entre(DateTime desde, DateTime hasta, {required String nombre}) => RangoFechas(
        desde: DateTime(desde.year, desde.month, desde.day),
        hasta: DateTime(hasta.year, hasta.month, hasta.day),
        nombre: nombre,
      );

  bool contiene(DateTime fecha) {
    if (desde != null && fecha.isBefore(desde!)) return false;
    // El día de "hasta" cuenta completo, hasta las 23:59.
    if (hasta != null && fecha.isAfter(hasta!.add(const Duration(days: 1)))) return false;
    return true;
  }

  List<T> filtrar<T>(List<T> elementos, DateTime Function(T) fecha) =>
      desde == null && hasta == null ? elementos : elementos.where((e) => contiene(fecha(e))).toList();
}
