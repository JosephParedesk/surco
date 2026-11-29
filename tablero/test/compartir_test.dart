import 'package:flutter_test/flutter_test.dart';
import 'package:tablero/domain/model/registro_precio.dart';
import 'package:tablero/ui/compartir.dart';

import 'falsos.dart';

void main() {
  final hoy = DateTime(2026, 10, 9, 7, 55);

  RegistroPrecio registro({int precio = 120000, Tendencia tendencia = Tendencia.subio}) => RegistroPrecio(
        id: 1,
        producto: papa,
        mercado: plaza,
        unidad: bulto,
        precio: precio,
        tendencia: tendencia,
        reportadoPor: 'Doña Rosa',
        fecha: hoy,
      );

  test('el mensaje para WhatsApp se entiende solo, sin abrir la aplicación', () {
    final mensaje = mensajeDePrecio(registro(), ahora: hoy);

    expect(mensaje, contains('Papa: \$120.000 por bulto'));
    expect(mensaje, contains('Plaza de Mercado de Valle Alto · Hoy, 7:55 a. m.'));
    expect(mensaje, contains('Subió frente al precio anterior'));
    expect(mensaje, contains('Reportado por Doña Rosa'));
    // Dice de dónde salió el dato: el mensaje se reenvía y hay que poder rastrearlo.
    expect(mensaje, contains('Surco'));
  });

  test('cuando el precio no cambió el mensaje no dice que subió ni que bajó', () {
    final mensaje = mensajeDePrecio(registro(tendencia: Tendencia.igual), ahora: hoy);

    expect(mensaje, contains('Igual que el precio anterior'));
    expect(mensaje, isNot(contains('Subió')));
    expect(mensaje, isNot(contains('Bajó')));
  });
}
