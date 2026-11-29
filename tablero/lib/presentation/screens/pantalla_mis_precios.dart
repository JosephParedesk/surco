import 'package:flutter/material.dart';
import 'package:tablero/domain/model/error_app.dart';
import 'package:tablero/domain/model/evento_uso.dart';
import 'package:tablero/domain/model/registro_precio.dart';
import 'package:tablero/estado/estado_precios.dart';
import 'package:tablero/ui/compartir.dart';
import 'package:tablero/ui/formatos.dart';
import 'package:tablero/ui/iconos_producto.dart';
import 'package:tablero/ui/tema.dart';
import 'package:tablero/ui/tendencia_visual.dart';
import 'package:tablero/ui/widgets/insignia_tendencia.dart';

/// HU-15: "Mis reportes", lo que el productor ha reportado, con la posibilidad de corregirlo o
/// borrarlo. La pestaña solo existe para cuentas con sesión abierta.
///
/// Hasta ahora un precio mal digitado se quedaba así para siempre y seguía contando en la
/// estadística del tablero. Cada quien puede arreglar lo suyo, y solo lo suyo: quién es el autor lo
/// comprueba el servidor con el token.
class PantallaMisPrecios extends StatelessWidget {
  const PantallaMisPrecios({super.key, required this.estado});
  final EstadoPrecios estado;

  @override
  Widget build(BuildContext context) {
    final mios = estado.misRegistros();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Mis reportes', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
        Text('Los precios que ha reportado ${estado.usuarioActual?.nombre ?? ''}.',
            style: const TextStyle(color: Colores.apagado)),
        const SizedBox(height: 18),
        if (mios.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('Todavía no ha reportado ningún precio. Cuando lo haga, aparecerá aquí y lo podrá '
                'corregir o borrar.', textAlign: TextAlign.center),
          )
        else
          for (final registro in mios) _MiPrecio(registro: registro, estado: estado),
      ],
    );
  }
}

class _MiPrecio extends StatelessWidget {
  const _MiPrecio({required this.registro, required this.estado});
  final RegistroPrecio registro;
  final EstadoPrecios estado;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: decoracionTarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconoProducto(producto: registro.producto, tamano: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(registro.producto.nombre,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                    Text('${registro.mercado.nombre} · por ${registro.unidad.singular}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colores.apagado, fontSize: 13)),
                  ],
                ),
              ),
              Icon(registro.tendencia.icon, size: 18, color: colorTendencia(registro.tendencia)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(formatearPrecio(registro.precio),
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colores.verdeOscuro)),
              ),
              Text(formatearCuando(registro.fecha, estado.ahora()),
                  style: const TextStyle(color: Colores.apagado, fontSize: 12)),
            ],
          ),
          const Divider(height: 22),
          Row(
            children: [
              TextButton.icon(
                key: Key('corregir-${registro.id}'),
                onPressed: () => _corregir(context),
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: const Text('Corregir'),
                style: _botonCompacto(Colores.verde),
              ),
              TextButton.icon(
                key: Key('borrar-${registro.id}'),
                onPressed: () => _borrar(context),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Borrar'),
                style: _botonCompacto(Colores.naranja),
              ),
              const Spacer(),
              IconButton(
                onPressed: () {
                  estado.uso.anotar(TipoEvento.compartir, productoId: registro.producto.id);
                  compartirTexto(mensajeDePrecio(registro, ahora: estado.ahora()));
                },
                icon: const Icon(Icons.share_rounded, size: 18),
                color: Colores.apagado,
                tooltip: 'Compartir este precio',
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Compacto para que los dos botones y el de compartir quepan en el ancho de un celular.
  static ButtonStyle _botonCompacto(Color color) => TextButton.styleFrom(
        foregroundColor: color,
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 10),
      );

  Future<void> _corregir(BuildContext context) async {
    final controlador = TextEditingController(text: registro.precio.toString());
    var tendencia = registro.tendencia;

    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Corregir el precio de ${registro.producto.nombre}'),
        content: StatefulBuilder(
          builder: (context, actualizar) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controlador,
                autofocus: true,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: 'Precio por ${registro.unidad.singular}'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<Tendencia>(
                initialValue: tendencia,
                decoration: const InputDecoration(labelText: '¿Cómo cambió?'),
                items: [
                  for (final t in Tendencia.values) DropdownMenuItem(value: t, child: Text(t.label)),
                ],
                onChanged: (valor) => actualizar(() => tendencia = valor ?? tendencia),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Guardar')),
        ],
      ),
    );
    if (confirmado != true || !context.mounted) return;

    final precio = int.tryParse(controlador.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    await _avisar(
      context,
      () => estado.corregirMiPrecio(registro: registro, precio: precio, tendencia: tendencia),
      'Precio corregido.',
    );
  }

  Future<void> _borrar(BuildContext context) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Borrar este precio?'),
        content: Text('Se quitará ${formatearPrecio(registro.precio)} de ${registro.producto.nombre} '
            'en ${registro.mercado.nombre}. No se puede recuperar.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No, dejarlo')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colores.naranja),
            child: const Text('Sí, borrar'),
          ),
        ],
      ),
    );
    if (confirmado != true || !context.mounted) return;

    await _avisar(context, () => estado.borrarMiPrecio(registro), 'Precio borrado.');
  }

  /// Hace la operación y cuenta en qué quedó. Los errores del servidor (por ejemplo, un precio que
  /// otra persona ya borró) llegan como ErrorApp con el mensaje en español.
  Future<void> _avisar(BuildContext context, Future<void> Function() operacion, String exito) async {
    final mensajero = ScaffoldMessenger.of(context);
    try {
      await operacion();
      mensajero.showSnackBar(SnackBar(content: Text(exito)));
    } on ErrorApp catch (e) {
      mensajero.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}
