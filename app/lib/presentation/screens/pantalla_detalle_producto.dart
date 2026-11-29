import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:surco/domain/model/evento_uso.dart';
import 'package:surco/domain/model/producto.dart';
import 'package:surco/domain/model/registro_precio.dart';
import 'package:surco/domain/usecase/consultar_estadisticas.dart';
import 'package:surco/estado/estado_precios.dart';
import 'package:surco/ui/compartir.dart';
import 'package:surco/ui/formatos.dart';
import 'package:surco/ui/iconos_producto.dart';
import 'package:surco/ui/tema.dart';
import 'package:surco/ui/tendencia_visual.dart';
import 'package:surco/ui/widgets/indicadores.dart';
import 'package:surco/ui/widgets/insignia_tendencia.dart';

const _coloresMercado = [Color(0xFF7E57C2), Color(0xFF2E7D1F), Color(0xFFE8620F), Color(0xFF1E88E5)];

class PantallaDetalleProducto extends StatefulWidget {
  const PantallaDetalleProducto({super.key, required this.estado, required this.producto, required this.alVolver});
  final EstadoPrecios estado;
  final Producto producto;
  final VoidCallback alVolver;

  @override
  State<PantallaDetalleProducto> createState() => _EstadoPantallaDetalleProducto();
}

class _EstadoPantallaDetalleProducto extends State<PantallaDetalleProducto> {
  Mercado? _mercado;
  Unidad? _unidad;
  String? _persona;

  int get _filtrosActivos => [_mercado, _unidad, _persona].where((f) => f != null).length;

  @override
  Widget build(BuildContext context) {
    final historial = widget.estado.historialDe(widget.producto);
    final filtrados = historial
        .where((r) => _mercado == null || r.mercado.id == _mercado!.id)
        .where((r) => _unidad == null || r.unidad.id == _unidad!.id)
        .where((r) => _persona == null || r.reportadoPor == _persona)
        .toList();
    // Un precio se compara con todos los reportes de su misma unidad, haya filtros o no (HU-11).
    final dudosos = {
      for (final unidad in historial.map((r) => r.unidad.id).toSet())
        ...ConsultarEstadisticas.atipicos(historial.where((r) => r.unidad.id == unidad).toList())
            .map((r) => r.id),
    };
    final confirmados = ConsultarEstadisticas.confirmados(historial);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            IconButton.outlined(onPressed: widget.alVolver, icon: const Icon(Icons.arrow_back)),
            const SizedBox(width: 8),
            IconoProducto(producto: widget.producto, tamano: 36),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.producto.nombre, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                  const Text('Historial de precios', style: TextStyle(color: Colores.apagado)),
                ],
              ),
            ),
            if (historial.isNotEmpty)
              IconButton.filled(
                onPressed: () {
                  widget.estado.uso
                      .anotar(TipoEvento.compartir, productoId: widget.producto.id);
                  compartirTexto(mensajeDePrecio(historial.first, ahora: widget.estado.ahora()));
                },
                icon: const Icon(Icons.share_rounded),
                tooltip: 'Compartir este precio',
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (historial.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('Todavía no hay precios de este producto. ¡Sea el primero en registrar uno!',
                textAlign: TextAlign.center),
          )
        else ...[
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () => _abrirFiltros(historial),
              icon: const Icon(Icons.tune, color: Colores.verde),
              label: Text(_filtrosActivos == 0 ? 'Filtrar' : 'Filtrar ($_filtrosActivos)',
                  style: const TextStyle(color: Colores.texto, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 10),
          if (filtrados.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('No hay precios con esos filtros. Pruebe quitando alguno.', textAlign: TextAlign.center),
            )
          else ...[
            _Resumen(registros: filtrados),
            const SizedBox(height: 14),
            // Comparar mercados no tiene sentido si se está mirando uno solo, así que este panel
            // ignora el filtro de mercado y usa el resto.
            _DondePaganMejor(
              registros: historial
                  .where((r) => _unidad == null || r.unidad.id == _unidad!.id)
                  .where((r) => _persona == null || r.reportadoPor == _persona)
                  .toList(),
              producto: widget.producto,
            ),
            _ComparacionSemanal(registros: filtrados, ahora: widget.estado.ahora()),
            const SizedBox(height: 14),
            _Grafica(registros: filtrados),
            const SizedBox(height: 20),
            const Text('Quién reportó cada precio', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            for (final r in filtrados)
              _Reporte(
                registro: r,
                ahora: widget.estado.ahora(),
                estado: widget.estado,
                confirmado: confirmados.contains(r.id),
                revisar: dudosos.contains(r.id),
              ),
          ],
        ],
      ],
    );
  }

  Future<void> _abrirFiltros(List<RegistroPrecio> historial) async {
    // Solo se ofrecen los filtros que de verdad aparecen en el historial.
    final mercados = widget.estado.catalogo.mercados
        .where((m) => historial.any((r) => r.mercado.id == m.id))
        .toList();
    final unidadesUsadas = widget.estado.catalogo.unidades
        .where((u) => historial.any((r) => r.unidad.id == u.id))
        .toList();
    final personas = historial.map((r) => r.reportadoPor).toSet().toList();

    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) {
          void update(VoidCallback change) {
            setState(change);
            setSheet(() {});
          }

          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Filtrar precios', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                DropdownButtonFormField<Mercado?>(
                  initialValue: _mercado,
                  decoration: const InputDecoration(labelText: 'Mercado'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Todos los mercados')),
                    for (final m in mercados) DropdownMenuItem(value: m, child: Text(m.nombre)),
                  ],
                  onChanged: (v) {
                    update(() => _mercado = v);
                    widget.estado.uso.anotar(TipoEvento.filtrar, detalle: 'mercado',
                        productoId: widget.producto.id, mercadoId: v?.id);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<Unidad?>(
                  initialValue: _unidad,
                  decoration: const InputDecoration(labelText: 'Unidad'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Todas las unidades')),
                    for (final u in unidadesUsadas) DropdownMenuItem(value: u, child: Text(u.singular)),
                  ],
                  onChanged: (v) {
                    update(() => _unidad = v);
                    widget.estado.uso.anotar(TipoEvento.filtrar, detalle: 'unidad',
                        productoId: widget.producto.id);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: _persona,
                  decoration: const InputDecoration(labelText: 'Persona'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Todas las personas')),
                    for (final p in personas) DropdownMenuItem(value: p, child: Text(p)),
                  ],
                  onChanged: (v) {
                    update(() => _persona = v);
                    widget.estado.uso.anotar(TipoEvento.filtrar, detalle: 'quién reportó',
                        productoId: widget.producto.id);
                  },
                ),
                const SizedBox(height: 16),
                FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Listo')),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen({required this.registros});
  final List<RegistroPrecio> registros;

  @override
  Widget build(BuildContext context) {
    final precios = registros.map((r) => r.precio);
    return Row(
      children: [
        _Dato('MÁS BARATO', precios.reduce(math.min), Colores.verdeOscuro),
        const SizedBox(width: 8),
        _Dato('MÁS CARO', precios.reduce(math.max), Colores.naranja),
        const SizedBox(width: 8),
        _Dato('ÚLTIMO', registros.first.precio, Colores.texto),
      ],
    );
  }
}

/// "Esta semana está en X; la semana pasada estaba en Y": la comparación que de verdad usa el
/// productor para decidir si vender hoy o esperar.
class _ComparacionSemanal extends StatelessWidget {
  const _ComparacionSemanal({required this.registros, required this.ahora});
  final List<RegistroPrecio> registros;
  final DateTime ahora;

  @override
  Widget build(BuildContext context) {
    final variacion = ConsultarEstadisticas.variacionSemanal(registros, hasta: ahora);
    final estaSemana = registros.where((r) => ahora.difference(r.fecha).inDays < 7).map((r) => r.precio).toList();
    final semanaPasada = registros
        .where((r) => ahora.difference(r.fecha).inDays >= 7 && ahora.difference(r.fecha).inDays < 14)
        .map((r) => r.precio)
        .toList();

    if (variacion == null || estaSemana.isEmpty || semanaPasada.isEmpty) {
      return const SizedBox.shrink();
    }
    final ahoraPrecio = ConsultarEstadisticas.mediana(estaSemana);
    final antes = ConsultarEstadisticas.mediana(semanaPasada);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: decoracionTarjeta(),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ESTA SEMANA',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colores.apagado)),
                Text(formatearPrecio(ahoraPrecio),
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colores.verdeOscuro)),
                Text('la semana pasada: ${formatearPrecio(antes)}',
                    style: const TextStyle(fontSize: 12, color: Colores.apagado)),
              ],
            ),
          ),
          VariacionSemanal(variacion: variacion, tamano: 16),
        ],
      ),
    );
  }
}

/// "¿Dónde se está pagando mejor?": el precio típico de este producto en cada mercado, de mayor a
/// menor. Es la pregunta con la que el productor decide a qué mercado llevar la carga.
///
/// Se usa la mediana y no el promedio para que un precio mal digitado no mueva la comparación.
/// Los precios se comparan dentro de una sola unidad: mezclar el precio del bulto con el de la
/// canastilla daría una comparación falsa. Se toma la unidad en la que más se ha reportado.
Unidad? _unidadMasReportada(List<RegistroPrecio> registros) {
  final reportesPorUnidad = <Unidad, int>{};
  for (final r in registros) {
    reportesPorUnidad.update(r.unidad, (n) => n + 1, ifAbsent: () => 1);
  }
  if (reportesPorUnidad.isEmpty) return null;
  return (reportesPorUnidad.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
}

class _DondePaganMejor extends StatelessWidget {
  const _DondePaganMejor({required this.registros, required this.producto});
  final List<RegistroPrecio> registros;
  final Producto producto;

  @override
  Widget build(BuildContext context) {
    final unidad = _unidadMasReportada(registros);
    if (unidad == null) return const SizedBox.shrink();

    final porMercado = ConsultarEstadisticas.precioTipicoPorMercado(registros, producto, unidad).entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    // Con un solo mercado no hay nada que comparar.
    if (porMercado.length < 2) return const SizedBox.shrink();

    final mejor = porMercado.first.value;
    final diferencia = mejor - porMercado.last.value;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: decoracionTarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('¿Dónde se está pagando mejor?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          Text('Precio típico por ${unidad.singular} en cada mercado.',
              style: const TextStyle(color: Colores.apagado, fontSize: 13)),
          const SizedBox(height: 14),
          for (final (indice, entrada) in porMercado.indexed)
            _BarraMercado(
              mercado: entrada.key.nombre,
              precio: entrada.value,
              proporcion: entrada.value / mejor,
              elMejor: indice == 0,
            ),
          const Divider(height: 20),
          Text('Entre el mercado que mejor paga y el que menos hay ${formatearPrecio(diferencia)} '
              'de diferencia por ${unidad.singular}.',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colores.verdeOscuro)),
        ],
      ),
    );
  }
}

class _BarraMercado extends StatelessWidget {
  const _BarraMercado({
    required this.mercado,
    required this.precio,
    required this.proporcion,
    required this.elMejor,
  });
  final String mercado;
  final int precio;
  final double proporcion;
  final bool elMejor;

  @override
  Widget build(BuildContext context) {
    final color = elMejor ? Colores.verdeOscuro : Colores.verde;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (elMejor) ...[
                const Icon(Icons.emoji_events_rounded, size: 16, color: Colores.verdeOscuro),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(mercado,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: elMejor ? FontWeight.w800 : FontWeight.w600)),
              ),
              const SizedBox(width: 8),
              Text(formatearPrecio(precio), style: TextStyle(fontWeight: FontWeight.w900, color: color)),
            ],
          ),
          const SizedBox(height: 4),
          // La barra crece al entrar, para que la comparación se lea y no sea solo números.
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 10,
              color: Colores.borde,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: proporcion),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                builder: (context, valor, _) => FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: valor,
                  child: Container(color: color),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato(this.label, this.precio, this.color);
  final String label;
  final int precio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: decoracionTarjeta(),
        child: Column(
          children: [
            Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colores.apagado)),
            FittedBox(
              child: Text(formatearPrecio(precio), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color)),
            ),
          ],
        ),
      ),
    );
  }
}

class _SerieMercado {
  _SerieMercado(this.mercado, this.color);
  final Mercado mercado;
  final Color color;
  final spots = <FlSpot>[];
}

class _Grafica extends StatelessWidget {
  const _Grafica({required this.registros});
  final List<RegistroPrecio> registros;

  static double _dia(DateTime d) => DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch / 86400000;

  @override
  Widget build(BuildContext context) {
    // Una sola unidad: en la misma línea, un bulto de $45.000 y una libra de $5.000 parecen un
    // desplome del precio que nunca pasó.
    final unidad = _unidadMasReportada(registros)!;
    final producto = registros.first.producto;
    final otrasUnidades = registros.map((r) => r.unidad).where((u) => u != unidad).toSet();

    // Un punto por mercado y por día, el promedio de ese día: con varios reportes el mismo día la
    // línea subía y bajaba en vertical y parecía devolverse en el tiempo.
    final mercados = <int, Mercado>{for (final r in registros.reversed) r.mercado.id: r.mercado};
    final series = <_SerieMercado>[];
    for (final mercado in mercados.values) {
      final dias = ConsultarEstadisticas.serieDiaria(
          registros.where((r) => r.mercado.id == mercado.id).toList(), producto, unidad);
      if (dias.isEmpty) continue;
      // El color sale del puesto en la gráfica y no del id del mercado, para que no se repita.
      series.add(_SerieMercado(mercado, _coloresMercado[series.length % _coloresMercado.length])
        ..spots.addAll([for (final d in dias) FlSpot(_dia(d.dia), d.promedio.toDouble())]));
    }
    final puntos = [for (final s in series) ...s.spots];
    final xs = puntos.map((p) => p.x);
    // Una etiqueta por día se encima con la de al lado y queda ilegible: se reparten cuatro a lo
    // largo del eje, siempre con el primer y el último día.
    final dias = xs.toSet().toList()..sort();
    final fechasVisibles = {
      for (var i = 0; i < 4; i++) dias[(i * (dias.length - 1) / 3).round()],
    };
    final ys = puntos.map((p) => p.y);
    final minX = xs.reduce(math.min) - 1, maxX = xs.reduce(math.max) + 1;
    final minY = ys.reduce(math.min), maxY = ys.reduce(math.max);
    final margenY = math.max((maxY - minY) * 0.2, minY * 0.1);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: decoracionTarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Precio por mercado', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          Text('Por ${unidad.singular}, un punto por día. Cada color es un mercado distinto.',
              style: const TextStyle(color: Colores.apagado, fontSize: 13)),
          if (otrasUnidades.isNotEmpty)
            Text(
                'No incluye los precios por ${otrasUnidades.map((u) => u.singular).join(' ni por ')}: '
                'para verlos, filtre por esa unidad.',
                style: const TextStyle(color: Colores.apagado, fontSize: 13)),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                minX: minX,
                maxX: maxX,
                minY: minY - margenY,
                maxY: maxY + margenY,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                lineTouchData: const LineTouchData(enabled: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 44,
                      getTitlesWidget: (value, meta) => value == meta.min || value == meta.max
                          ? const SizedBox.shrink()
                          : Text(formatearPrecioCorto(value), style: const TextStyle(fontSize: 11, color: Colores.apagado)),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      reservedSize: 26,
                      getTitlesWidget: (value, meta) {
                        if (!fechasVisibles.contains(value)) return const SizedBox.shrink();
                        final d = DateTime.fromMillisecondsSinceEpoch((value * 86400000).round(), isUtc: true);
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(formatearDia(d),
                              style: const TextStyle(fontSize: 11, color: Colores.apagado)),
                        );
                      },
                    ),
                  ),
                ),
                lineBarsData: [
                  for (final s in series)
                    LineChartBarData(spots: s.spots, color: s.color, barWidth: 3, dotData: const FlDotData(show: true)),
                ],
              ),
            ),
          ),
          const Divider(height: 24),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              for (final s in series)
                // Acotado: hay nombres de mercado largos y en el celular no caben dos seguidos.
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.circle, size: 10, color: s.color),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(s.mercado.nombre,
                          overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                    ),
                  ]),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Reporte extends StatelessWidget {
  const _Reporte({
    required this.registro,
    required this.ahora,
    required this.estado,
    required this.confirmado,
    required this.revisar,
  });
  final RegistroPrecio registro;
  final DateTime ahora;
  final EstadoPrecios estado;
  final bool confirmado;
  final bool revisar;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: decoracionTarjeta(),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Wrap y no Row: en un celular angosto la marca baja de renglón en vez de desbordarse.
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(formatearPrecio(registro.precio),
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colores.verdeOscuro)),
                        // Si otra persona lo respalda, el precio raro es real: manda «confirmado».
                        if (confirmado)
                          const MarcaConfirmado()
                        else if (revisar)
                          const MarcaAtipico(),
                      ],
                    ),
                    Text('por ${registro.unidad.singular}', style: const TextStyle(color: Colores.apagado)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(registro.tendencia.icon, size: 16, color: colorTendencia(registro.tendencia)),
                    const SizedBox(width: 4),
                    Text(registro.tendencia.label,
                        style: TextStyle(fontWeight: FontWeight.w700, color: colorTendencia(registro.tendencia))),
                  ]),
                  Text(formatearCuando(registro.fecha, ahora), style: const TextStyle(fontSize: 12, color: Colores.apagado)),
                ],
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            children: [
              const Icon(Icons.person, size: 16, color: Colores.apagado),
              const SizedBox(width: 4),
              Text(registro.reportadoPor, style: const TextStyle(color: Colores.apagado)),
              const SizedBox(width: 14),
              const Icon(Icons.location_on, size: 16, color: Color(0xFF7E57C2)),
              const SizedBox(width: 4),
              Expanded(
                child: Text(registro.mercado.nombre,
                    overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colores.apagado)),
              ),
              // Solo el ícono: con el nombre de quien reportó y el del mercado, un botón con
              // texto no cabe en la pantalla de un celular.
              IconButton(
                onPressed: () {
                  estado.uso.anotar(TipoEvento.compartir, productoId: registro.producto.id);
                  compartirTexto(mensajeDePrecio(registro, ahora: ahora));
                },
                icon: const Icon(Icons.share_rounded, size: 18),
                color: Colores.verde,
                tooltip: 'Compartir este precio',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
