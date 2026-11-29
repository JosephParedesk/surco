const _meses = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

/// 38000 -> "$38.000"
String formatearPrecio(int value) {
  final digits = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '\$$buffer';
}

/// 38000 -> "$38k" (ejes de la gráfica)
///
/// Lleva un decimal cuando hace falta ("$5,5k"): en un eje que va de $5.000 a $6.000, redondear a
/// miles dejaba dos marcas seguidas que decían "$6k".
String formatearPrecioCorto(num value) {
  if (value < 1000) return '\$${value.round()}';
  final miles = (value / 100).round() / 10;
  final texto = miles == miles.roundToDouble() ? '${miles.round()}' : miles.toStringAsFixed(1).replaceAll('.', ',');
  return '\$${texto}k';
}

/// "3 sep"
String formatearDia(DateTime fecha) => '${fecha.day} ${_meses[fecha.month - 1]}';

/// "7:55 a. m."
String formatearHora(DateTime fecha) {
  final hour = fecha.hour % 12 == 0 ? 12 : fecha.hour % 12;
  final minute = fecha.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${fecha.hour < 12 ? 'a. m.' : 'p. m.'}';
}

/// "Hoy, 7:55 a. m." / "Ayer, 4:10 p. m." / "3 sep, 9:00 a. m."
String formatearCuando(DateTime fecha, DateTime ahora) {
  final day = DateTime(fecha.year, fecha.month, fecha.day);
  final today = DateTime(ahora.year, ahora.month, ahora.day);
  final label = switch (today.difference(day).inDays) {
    0 => 'Hoy',
    1 => 'Ayer',
    _ => formatearDia(fecha),
  };
  return '$label, ${formatearHora(fecha)}';
}

String saludo(DateTime ahora) => ahora.hour < 12
    ? 'Buenos días'
    : ahora.hour < 19
        ? 'Buenas tardes'
        : 'Buenas noches';
