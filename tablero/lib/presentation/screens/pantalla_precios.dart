import 'package:flutter/material.dart';
import 'package:tablero/domain/model/evento_uso.dart';
import 'package:tablero/domain/model/producto.dart';
import 'package:tablero/domain/model/registro_precio.dart';
import 'package:tablero/estado/estado_precios.dart';
import 'package:tablero/estado/preferencias.dart';
import 'package:tablero/ui/formatos.dart';
import 'package:tablero/ui/iconos_producto.dart';
import 'package:tablero/ui/tema.dart';
import 'package:tablero/ui/widgets/boton_chip.dart';
import 'package:tablero/ui/widgets/indicadores.dart';
import 'package:tablero/ui/widgets/insignia_tendencia.dart';
import 'package:tablero/ui/widgets/minigrafica.dart';

class PantallaPrecios extends StatefulWidget {
  const PantallaPrecios({
    super.key,
    required this.estado,
    required this.preferencias,
    required this.onProducto,
  });
  final EstadoPrecios estado;
  final Preferencias preferencias;
  final ValueChanged<Producto> onProducto;

  @override
  State<PantallaPrecios> createState() => _EstadoPantallaPrecios();
}

class _EstadoPantallaPrecios extends State<PantallaPrecios> {
  String _busqueda = '';
  int? _productoId;
  bool _soloMisProductos = false;

  @override
  Widget build(BuildContext context) {
    final preferencias = widget.preferencias;
    // Los productos que sigue el productor van primero: es lo que viene a ver.
    final ultimos = widget.estado.ultimoPorProducto().toList()
      ..sort((a, b) {
        final unoEsMio = preferencias.esFavorito(a.producto.id) ? 0 : 1;
        final otroEsMio = preferencias.esFavorito(b.producto.id) ? 0 : 1;
        return unoEsMio.compareTo(otroEsMio);
      });
    // Con el filtro de "mis cultivos" puesto, los demás desaparecen también de los chips.
    final deMisProductos =
        ultimos.where((r) => !_soloMisProductos || preferencias.esFavorito(r.producto.id)).toList();
    final q = _busqueda.trim().toLowerCase();
    final visibles = deMisProductos
        .where((r) => _productoId == null || r.producto.id == _productoId)
        .where((r) => q.isEmpty || r.producto.nombre.toLowerCase().contains(q) || r.mercado.nombre.toLowerCase().contains(q))
        .toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Precios', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
        const Text('Elija un producto para ver sus precios.', style: TextStyle(color: Colores.apagado)),
        const SizedBox(height: 14),
        TextField(
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar producto...'),
          onChanged: (v) {
            setState(() => _busqueda = v);
            // Lo que se busca y no se encuentra es lo que dice qué productos le faltan al
            // catálogo (HU-14). Mientras se escribe solo se queda el término final.
            widget.estado.uso.anotarBusqueda(v);
          },
        ),
        const SizedBox(height: 12),
        // El filtro de "mis cultivos" solo tiene sentido cuando ya marcó alguno.
        if (preferencias.favoritos.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: BotonChip(
                label: 'Solo mis cultivos (${preferencias.favoritos.length})',
                icono: (Icons.star_rounded, Colores.naranja),
                selected: _soloMisProductos,
                onTap: () {
                  setState(() => _soloMisProductos = !_soloMisProductos);
                  widget.estado.uso.anotar(TipoEvento.filtrar, detalle: 'solo mis cultivos');
                },
              ),
            ),
          ),
        FilaChips(children: [
          BotonChip(
              label: 'Todos',
              icono: figuraDeTodas,
              selected: _productoId == null,
              onTap: () => setState(() => _productoId = null)),
          for (final r in deMisProductos)
            BotonChip(
              label: r.producto.nombre,
              icono: IconoProducto.figuraDe(r.producto),
              imagen: imagenDe(r.producto.nombre),
              selected: _productoId == r.producto.id,
              onTap: () {
                setState(() => _productoId = r.producto.id);
                widget.estado.uso.anotar(TipoEvento.filtrar, detalle: 'producto',
                    productoId: r.producto.id);
              },
            ),
        ]),
        const SizedBox(height: 14),
        if (visibles.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              ultimos.isEmpty
                  ? 'Todavía no hay precios registrados.'
                  : _soloMisProductos
                      ? 'Ninguno de sus cultivos tiene precios todavía.'
                      : 'No encontramos ese producto. Pruebe con otra palabra.',
              textAlign: TextAlign.center,
            ),
          ),
        for (final r in visibles)
          _TarjetaPrecio(
            registro: r,
            ahora: widget.estado.ahora(),
            esMio: preferencias.esFavorito(r.producto.id),
            alSeguir: () {
              widget.estado.uso.anotar(TipoEvento.seguirProducto, productoId: r.producto.id);
              preferencias.alternarFavorito(r.producto.id, precioActual: r.precio);
            },
            historico: widget.estado
                .serieDiaria(r.producto, r.unidad)
                .map((p) => p.promedio)
                .toList(),
            variacion: widget.estado.variacionSemanal(r.producto, r.unidad),
            onTap: () => widget.onProducto(r.producto),
          ),
      ],
    );
  }
}

class _TarjetaPrecio extends StatelessWidget {
  const _TarjetaPrecio({
    required this.registro,
    required this.ahora,
    required this.esMio,
    required this.alSeguir,
    required this.historico,
    required this.variacion,
    required this.onTap,
  });
  final RegistroPrecio registro;
  final DateTime ahora;

  /// Si el productor marcó este producto como uno de los que cultiva.
  final bool esMio;
  final VoidCallback alSeguir;

  /// Precio día a día, para la mini gráfica que muestra si viene subiendo o bajando.
  final List<int> historico;

  /// Cuánto cambió frente a la semana pasada, en tanto por uno.
  final double? variacion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: decoracionTarjeta(),
          child: Column(
            children: [
              Row(
                children: [
                  IconoProducto(producto: registro.producto, tamano: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(registro.producto.nombre,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                        Text('Por ${registro.unidad.singular}', style: const TextStyle(color: Colores.apagado)),
                      ],
                    ),
                  ),
                  InsigniaTendencia(tendencia: registro.tendencia),
                  IconButton(
                    onPressed: alSeguir,
                    icon: Icon(esMio ? Icons.star_rounded : Icons.star_border_rounded),
                    color: esMio ? Colores.naranja : Colores.apagado,
                    tooltip: esMio ? 'Quitar de mis cultivos' : 'Agregar a mis cultivos',
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('PRECIO',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colores.apagado)),
                        Text(formatearPrecio(registro.precio),
                            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Colores.verdeOscuro)),
                        Text('por ${registro.unidad.singular}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        MiniGrafica(valores: historico, ancho: 120, alto: 38),
                        const SizedBox(height: 4),
                        VariacionSemanal(variacion: variacion),
                        Text(registro.mercado.nombre,
                            textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text(formatearCuando(registro.fecha, ahora),
                            style: const TextStyle(color: Colores.apagado, fontSize: 12)),
                        // Un precio de hace más de una semana no sirve para decidir hoy.
                        if (Frescura.esViejo(registro.fecha, ahora)) Frescura(fecha: registro.fecha, ahora: ahora),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              Row(
                children: [
                  const Icon(Icons.person, size: 16, color: Colores.apagado),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text('Reportado por ${registro.reportadoPor}',
                        overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colores.apagado)),
                  ),
                  const Text('Ver historial →', style: TextStyle(color: Colores.verde, fontWeight: FontWeight.w800)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
