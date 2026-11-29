import 'package:flutter/material.dart';

import '../tema.dart';

/// Diálogo para marcar varias opciones de una lista: qué secciones imprimir, qué hojas descargar.
///
/// Bajarse o imprimir el tablero entero gasta papel y confunde: casi siempre se quiere una sola
/// cosa, la tabla o el historial. Devuelve lo marcado, o `null` si la persona canceló.
class EscogerVarias<T> extends StatefulWidget {
  const EscogerVarias({
    super.key,
    required this.titulo,
    required this.ayuda,
    required this.opciones,
    required this.iniciales,
    required this.etiqueta,
    required this.clave,
    this.detalle,
    this.aceptar = 'Listo',
  });

  final String titulo;

  /// Una línea chiquita bajo el título que explica qué va a pasar.
  final String ayuda;

  final List<T> opciones;
  final Set<T> iniciales;
  final String Function(T) etiqueta;

  /// Sufijo de la `Key` de cada casilla, para poder tocarla desde las pruebas.
  final String Function(T) clave;

  /// Explicación opcional debajo de cada opción.
  final String Function(T)? detalle;

  final String aceptar;

  @override
  State<EscogerVarias<T>> createState() => _EscogerVariasState<T>();
}

class _EscogerVariasState<T> extends State<EscogerVarias<T>> {
  late final _escogidas = {...widget.iniciales};

  @override
  Widget build(BuildContext context) {
    final detalle = widget.detalle;
    return AlertDialog(
      title: Text(widget.titulo),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.ayuda, style: const TextStyle(color: Colores.apagado, fontSize: 13)),
              const SizedBox(height: 8),
              for (final opcion in widget.opciones)
                CheckboxListTile(
                  key: Key(widget.clave(opcion)),
                  value: _escogidas.contains(opcion),
                  onChanged: (marcada) => setState(() {
                    if (marcada ?? false) {
                      _escogidas.add(opcion);
                    } else {
                      _escogidas.remove(opcion);
                    }
                  }),
                  activeColor: Colores.verde,
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  title: Text(widget.etiqueta(opcion)),
                  subtitle: detalle == null
                      ? null
                      : Text(detalle(opcion),
                          style: const TextStyle(color: Colores.apagado, fontSize: 12)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          key: const Key('confirmar-escoger'),
          onPressed: _escogidas.isEmpty ? null : () => Navigator.pop(context, _escogidas),
          child: Text(widget.aceptar),
        ),
      ],
    );
  }
}
