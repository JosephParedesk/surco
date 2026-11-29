import 'package:flutter/material.dart';
import 'package:tablero/domain/model/producto.dart';
import 'package:tablero/domain/model/registro_precio.dart';
import 'package:tablero/domain/usecase/consultar_alertas.dart';
import 'package:tablero/estado/estado_precios.dart';
import 'package:tablero/estado/preferencias.dart';
import 'package:tablero/ui/formatos.dart';
import 'package:tablero/ui/iconos_producto.dart';
import 'package:tablero/ui/tema.dart';
import 'package:tablero/ui/tendencia_visual.dart';
import 'package:tablero/ui/widgets/insignia_tendencia.dart';

import '../widgets/boton_grande.dart';

class PantallaInicio extends StatelessWidget {
  const PantallaInicio({
    super.key,
    required this.estado,
    required this.preferencias,
    required this.onVerPrecios,
    required this.onRegistrar,
    required this.onProducto,
  });

  final EstadoPrecios estado;
  final Preferencias preferencias;
  final VoidCallback onVerPrecios;
  final VoidCallback onRegistrar;
  final ValueChanged<Producto> onProducto;

  @override
  Widget build(BuildContext context) {
    final recientes = estado.ultimoPorProducto();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('${saludo(estado.ahora())} 👋',
            style: const TextStyle(color: Colores.verde, fontSize: 16, fontWeight: FontWeight.w700)),
        const Text('¿Qué desea hacer hoy?', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, height: 1.1)),
        const SizedBox(height: 4),
        const Text('Toque uno de los botones grandes.', style: TextStyle(color: Colores.apagado)),
        const SizedBox(height: 20),
        // Lo primero que ve el productor al abrir: qué cambió en lo suyo (HU-13).
        _Alertas(estado: estado, preferencias: preferencias, onProducto: onProducto),
        BotonGrande(
          icon: Icons.search_rounded,
          title: 'Ver precios',
          subtitle: 'Consulte cuánto cuestan los productos',
          color: Colores.verde,
          onTap: onVerPrecios,
        ),
        const SizedBox(height: 14),
        BotonGrande(
          icon: Icons.add_circle_rounded,
          title: 'Registrar un precio',
          subtitle: 'Cuente a qué precio vendió',
          color: Colores.naranja,
          onTap: onRegistrar,
        ),
        const SizedBox(height: 28),
        Row(
          children: [
            const Expanded(
              child: Text('Precios de hoy', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
            ),
            TextButton(
              onPressed: onVerPrecios,
              child: const Text('Ver todos', style: TextStyle(color: Colores.verde, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        if (recientes.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('Todavía no hay precios registrados. ¡Registre el primero!', textAlign: TextAlign.center),
          ),
        for (final r in recientes) _PrecioTile(registro: r, onTap: () => onProducto(r.producto)),
      ],
    );
  }
}

/// Avisos de cambio de precio en los productos que el productor sigue (HU-13).
///
/// No son notificaciones del sistema: el aviso aparece cuando la aplicación consulta precios, al
/// abrirse o al deslizar hacia abajo. Para que llegue con el celular apagado haría falta un
/// servidor despierto empujando notificaciones, que queda para después del piloto.
class _Alertas extends StatelessWidget {
  const _Alertas({required this.estado, required this.preferencias, required this.onProducto});
  final EstadoPrecios estado;
  final Preferencias preferencias;
  final ValueChanged<Producto> onProducto;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: preferencias,
      builder: (context, _) {
        final alertas = estado.alertas(
          seguidos: preferencias.favoritos,
          preciosVistos: preferencias.preciosVistos,
        );
        if (alertas.isEmpty) return const SizedBox.shrink();

        return Container(
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(16),
          decoration: decoracionTarjeta(color: Colores.naranjaSuave, border: Colores.naranja),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.notifications_active_rounded, color: Colores.naranja),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      alertas.length == 1
                          ? 'Cambió el precio de un producto suyo'
                          : 'Cambió el precio de ${alertas.length} productos suyos',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (final alerta in alertas)
                _FilaAlerta(
                  alerta: alerta,
                  onTap: () {
                    preferencias.marcarVistos({alerta.producto.id: alerta.precioNuevo});
                    onProducto(alerta.producto);
                  },
                ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => preferencias.marcarVistos(
                      {for (final a in alertas) a.producto.id: a.precioNuevo}),
                  child: const Text('Entendido', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FilaAlerta extends StatelessWidget {
  const _FilaAlerta({required this.alerta, required this.onTap});
  final Alerta alerta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = alerta.subio ? Colores.naranja : Colores.verdeOscuro;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            IconoProducto(producto: alerta.producto, tamano: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(alerta.producto.nombre,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text(
                      'de ${formatearPrecio(alerta.precioAnterior)} a '
                      '${formatearPrecio(alerta.precioNuevo)} por ${alerta.unidad.singular}',
                      style: const TextStyle(fontSize: 13, color: Colores.apagado)),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(alerta.subio ? Icons.trending_up_rounded : Icons.trending_down_rounded, color: color, size: 18),
            const SizedBox(width: 2),
            Text('${alerta.subio ? '+' : ''}${(alerta.variacion * 100).round()} %',
                style: TextStyle(fontWeight: FontWeight.w900, color: color)),
          ],
        ),
      ),
    );
  }
}

class _PrecioTile extends StatelessWidget {
  const _PrecioTile({required this.registro, required this.onTap});
  final RegistroPrecio registro;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: decoracionTarjeta(),
          child: Row(
            children: [
              IconoProducto(producto: registro.producto, tamano: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(registro.producto.nombre, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    Text(registro.mercado.nombre,
                        overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colores.apagado)),
                  ],
                ),
              ),
              Icon(registro.tendencia.icon, color: colorTendencia(registro.tendencia), size: 20),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(formatearPrecio(registro.precio), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                  Text('por ${registro.unidad.singular}', style: const TextStyle(fontSize: 12, color: Colores.apagado)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
