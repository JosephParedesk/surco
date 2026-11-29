import 'package:flutter/material.dart';

import '../tema.dart';

/// Lo que contestó la persona. Null si cerró la ventana sin calificar.
typedef Calificacion = ({int estrellas, String? comentario});

/// Pregunta qué le pareció una funcionalidad, de una a cinco estrellas.
///
/// El comentario es opcional a propósito: pedirlo obligatorio hace que la gente escriba cualquier
/// cosa para poder cerrar la ventana, y ese texto no sirve para nada.
Future<Calificacion?> preguntarCalificacion(BuildContext context, {required String texto}) =>
    showDialog<Calificacion>(
      context: context,
      builder: (context) => _DialogoCalificacion(texto: texto),
    );

class _DialogoCalificacion extends StatefulWidget {
  const _DialogoCalificacion({required this.texto});

  /// Lo que se califica, en infinitivo: "buscar un producto", "registrar un precio".
  final String texto;

  @override
  State<_DialogoCalificacion> createState() => _DialogoCalificacionState();
}

class _DialogoCalificacionState extends State<_DialogoCalificacion> {
  int _estrellas = 0;
  final _comentario = TextEditingController();

  @override
  void dispose() {
    _comentario.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('¿Cómo le ha parecido?', style: TextStyle(fontWeight: FontWeight.w900)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Cuéntenos qué tal le resulta ${widget.texto}.',
              style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 16),
          // Estrellas grandes y separadas: varios productores del piloto son personas mayores.
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  iconSize: 40,
                  tooltip: '$i de 5',
                  onPressed: () => setState(() => _estrellas = i),
                  icon: Icon(
                    i <= _estrellas ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: i <= _estrellas ? Colores.naranja : Colores.apagado,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _comentario,
            maxLines: 3,
            maxLength: 500,
            decoration: const InputDecoration(
              labelText: '¿Quiere contarnos algo más? (opcional)',
              hintText: 'Lo que le gustó o lo que le costó.',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Ahora no'),
        ),
        FilledButton(
          // Sin estrellas no hay nada que mandar: el comentario solo acompaña a la nota.
          onPressed: _estrellas == 0
              ? null
              : () => Navigator.of(context).pop((
                    estrellas: _estrellas,
                    comentario: _comentario.text.trim().isEmpty ? null : _comentario.text.trim(),
                  )),
          child: const Text('Enviar'),
        ),
      ],
    );
  }
}
