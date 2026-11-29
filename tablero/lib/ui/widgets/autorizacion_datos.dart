import 'package:flutter/material.dart';

import '../tema.dart';

/// Autorización de tratamiento de datos personales (Ley 1581 de 2012).
///
/// La ley pide que la autorización sea previa, expresa e informada, y que se pueda demostrar.
/// En el piloto la firma el productor en papel, en el taller: esta casilla no es la autorización
/// en sí, es la constancia de que esa firma existe. Por eso el texto completo sigue aquí, para
/// poder leérselo a la persona antes de que firme.
class AutorizacionDatos extends StatelessWidget {
  const AutorizacionDatos({
    super.key,
    required this.marcada,
    required this.alCambiar,
    this.titulo = 'Autorizo el tratamiento de mis datos',
    this.detalle = 'Se guardan su nombre y su celular. Su nombre aparece junto a los precios '
        'que reporte.',
  });

  final bool marcada;
  final ValueChanged<bool> alCambiar;
  final String titulo;
  final String detalle;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(4),
      decoration: decoracionTarjeta(),
      child: Column(
        children: [
          CheckboxListTile(
            key: const Key('autoriza-datos'),
            value: marcada,
            onChanged: (valor) => alCambiar(valor ?? false),
            activeColor: Colores.verde,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(titulo, style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(detalle, style: const TextStyle(fontSize: 13)),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => verTextoCompleto(context),
              child: const Text('Leer qué se guarda y qué derechos tiene',
                  style: TextStyle(color: Colores.verde, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }

  /// El texto que se le lee al productor antes de que firme.
  static void verTextoCompleto(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tratamiento de sus datos'),
        content: const SingleChildScrollView(
          child: Text(
            'Surco guarda su nombre y su número de celular.\n\n'
            '¿Para qué? Para que pueda entrar a la aplicación y para mostrar quién reportó cada '
            'precio. Su nombre es visible para los demás usuarios junto a los precios que usted '
            'registre; su celular no se le muestra a nadie.\n\n'
            'La aplicación también registra cómo se usa (qué pantallas se abren, qué se busca y '
            'qué se filtra) con un identificador del teléfono que no lleva su nombre.\n\n'
            'Sus datos no se venden ni se entregan a terceros.\n\n'
            'Usted puede en cualquier momento conocer, actualizar y corregir sus datos, pedir que '
            'los borren y retirar esta autorización. Para hacerlo, hable con el equipo de '
            'Surco.\n\n'
            'Esta autorización es voluntaria: puede consultar los precios sin tener cuenta. '
            'Solo hace falta para reportar precios.',
            style: TextStyle(height: 1.4),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Entendido')),
        ],
      ),
    );
  }
}
