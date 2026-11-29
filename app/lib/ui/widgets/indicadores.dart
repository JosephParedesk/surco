import 'package:flutter/material.dart';

import '../tema.dart';

/// Cuánto cambió el precio frente a la semana pasada: "+12 %" en naranja, "−5 %" en verde.
///
/// Lleva flecha además del color: hay gente que no distingue el verde del naranja.
class VariacionSemanal extends StatelessWidget {
  const VariacionSemanal({super.key, required this.variacion, this.tamano = 13});

  /// En tanto por uno: 0,12 es un alza del 12 %. `null` cuando no hay con qué comparar.
  final double? variacion;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    if (variacion == null) {
      return Text('—', style: TextStyle(fontSize: tamano, color: Colores.apagado));
    }
    final porcentaje = (variacion! * 100).round();
    if (porcentaje == 0) {
      return Text('igual', style: TextStyle(fontSize: tamano, color: Colores.apagado));
    }
    final subio = porcentaje > 0;
    final color = subio ? Colores.naranja : Colores.verdeOscuro;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(subio ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded, size: tamano + 2, color: color),
        const SizedBox(width: 2),
        Text('${subio ? '+' : ''}$porcentaje %',
            style: TextStyle(fontSize: tamano, fontWeight: FontWeight.w800, color: color)),
      ],
    );
  }
}

/// Qué tan viejo es un dato. Un precio de hace nueve días no sirve para decidir hoy.
class Frescura extends StatelessWidget {
  const Frescura({super.key, required this.fecha, required this.ahora, this.tamano = 11});
  final DateTime fecha;
  final DateTime ahora;
  final double tamano;

  /// A partir de una semana, el dato se marca como viejo.
  static bool esViejo(DateTime fecha, DateTime ahora) => ahora.difference(fecha).inDays >= 7;

  @override
  Widget build(BuildContext context) {
    final dias = ahora.difference(fecha).inDays;
    final texto = switch (dias) {
      0 => 'de hoy',
      1 => 'de ayer',
      _ => 'hace $dias días',
    };
    final viejo = esViejo(fecha, ahora);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (viejo) ...[
          Icon(Icons.schedule_rounded, size: tamano + 2, color: Colores.naranja),
          const SizedBox(width: 3),
        ],
        Text(texto,
            style: TextStyle(
              fontSize: tamano,
              color: viejo ? Colores.naranja : Colores.apagado,
              fontWeight: viejo ? FontWeight.w700 : FontWeight.w400,
            )),
      ],
    );
  }
}

/// Aviso de que un precio se sale de lo razonable y conviene confirmarlo (HU-11).
class MarcaAtipico extends StatelessWidget {
  const MarcaAtipico({super.key});

  @override
  Widget build(BuildContext context) => const _Marca(
        texto: 'revisar',
        icono: Icons.priority_high_rounded,
        color: Colores.naranja,
        fondo: Colores.naranjaSuave,
        explicacion: 'Se sale de lo que se ha reportado: puede ser un error de digitación.\n'
            'No se borra; conviene confirmarlo con otra persona.',
      );
}

/// Aviso de que otra persona respalda el precio con un reporte parecido (HU-11).
class MarcaConfirmado extends StatelessWidget {
  const MarcaConfirmado({super.key});

  @override
  Widget build(BuildContext context) => const _Marca(
        texto: 'confirmado',
        icono: Icons.check_rounded,
        color: Colores.verdeOscuro,
        fondo: Colores.verdeSuave,
        explicacion: 'Otra persona reportó un precio parecido en el mismo mercado\n'
            'en las 48 horas cercanas.',
      );
}

class _Marca extends StatelessWidget {
  const _Marca({
    required this.texto,
    required this.icono,
    required this.color,
    required this.fondo,
    required this.explicacion,
  });
  final String texto;
  final IconData icono;
  final Color color;
  final Color fondo;
  final String explicacion;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: explicacion,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(6)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 12, color: color),
            // Flexible: con la letra grande la marca puede no caber junto al precio.
            Flexible(
              child: Text(texto,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color)),
            ),
          ],
        ),
      ),
    );
  }
}
