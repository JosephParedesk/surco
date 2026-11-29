import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'domain/model/metricas.dart';
import 'domain/usecase/consultar_metricas.dart';
import 'estado/estado_precios.dart';
import 'pantalla_tablero.dart' show Panel;
import 'ui/formatos.dart';
import 'ui/tema.dart';
import 'ui/widgets/boton_chip.dart';

/// Panel de monitoreo: cómo se está usando la plataforma.
///
/// Solo lo ven las cuentas marcadas como administradoras. El servidor lo verifica en cada
/// petición; esconder la pestaña es una comodidad, no la medida de seguridad.
///
/// Todo lo que se muestra llega ya contado desde la API: aquí no se calcula ninguna estadística,
/// solo se dibuja.
class PantallaMonitoreo extends StatelessWidget {
  const PantallaMonitoreo({super.key, required this.estado});
  final EstadoPrecios estado;

  @override
  Widget build(BuildContext context) {
    final metricas = estado.metricas;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Monitoreo de uso',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
        const Text('Qué está haciendo la gente con la aplicación y qué opina de ella.',
            style: TextStyle(color: Colores.apagado)),
        const SizedBox(height: 16),
        FilaChips(children: [
          for (final dias in ConsultarMetricas.periodos)
            BotonChip(
              label: _nombreDelPeriodo(dias),
              icono: (Icons.calendar_month_rounded, Colores.verde),
              selected: estado.diasMetricas == dias,
              onTap: () => estado.cargarMetricas(dias: dias),
            ),
        ]),
        const SizedBox(height: 16),
        if (estado.errorMetricas != null)
          _Aviso(
            icono: Icons.wifi_off_rounded,
            texto: estado.errorMetricas!,
            accion: estado.cargarMetricas,
          )
        else if (metricas == null)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator(color: Colores.verde)),
          )
        else if (metricas.estaVacio)
          const _Aviso(
            icono: Icons.insights_rounded,
            texto: 'Todavía no hay uso registrado en este periodo. Los datos empiezan a '
                'aparecer cuando los productores usen la aplicación.',
          )
        else
          ..._contenido(context, metricas),
      ],
    );
  }

  List<Widget> _contenido(BuildContext context, Metricas m) {
    final promedio = m.promedioGeneral;
    return [
      // Lo que se ve de una: cuánta gente, cuánto uso y qué tan contenta está.
      Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          _Kpi(
            titulo: 'Acciones registradas',
            valor: '${m.eventos}',
            detalle: 'En ${_nombreDelPeriodo(estado.diasMetricas).toLowerCase()}',
            color: Colores.verde,
          ),
          _Kpi(
            titulo: 'Celulares distintos',
            valor: '${m.dispositivos}',
            detalle: 'Instalaciones que usaron la aplicación',
            color: Colores.verdeOscuro,
          ),
          _Kpi(
            titulo: 'Con cuenta',
            valor: '${(m.proporcionConCuenta * 100).round()} %',
            detalle: 'El resto consulta sin iniciar sesión',
            color: Colores.naranja,
          ),
          _Kpi(
            titulo: 'Calificación',
            valor: promedio == null ? '—' : '${promedio.toStringAsFixed(1)} / 5',
            detalle: promedio == null ? 'Nadie ha calificado todavía' : 'Promedio de las respuestas',
            color: Colores.naranja,
          ),
        ],
      ),
      const SizedBox(height: 16),
      _PanelAlto(child: _Actividad(porDia: m.porDia)),
      const SizedBox(height: 16),
      _DosColumnas(
        izquierda: _ListaConteo(
          titulo: 'Productos más consultados',
          subtitulo: 'Cuántas veces se abrió el historial de cada uno.',
          datos: m.productosConsultados,
          color: Colores.verde,
        ),
        derecha: _ListaConteo(
          titulo: 'Productos más compartidos',
          subtitulo: 'Los que salen del celular hacia WhatsApp.',
          datos: m.productosCompartidos,
          color: Colores.naranja,
          vacio: 'Todavía nadie ha compartido un precio.',
        ),
      ),
      const SizedBox(height: 16),
      _DosColumnas(
        izquierda: _ListaConteo(
          titulo: 'Qué filtran más',
          subtitulo: 'El filtro que la gente toca para encontrar lo que busca.',
          datos: m.filtrosUsados,
          color: Colores.verdeOscuro,
          vacio: 'Nadie ha usado los filtros en este periodo.',
        ),
        derecha: _ListaConteo(
          titulo: 'Qué hace la gente',
          subtitulo: 'Todas las acciones, de la más frecuente a la menos.',
          datos: [
            for (final c in m.porTipo)
              Conteo(etiqueta: nombreDeEvento(c.etiqueta), veces: c.veces),
          ],
          color: Colores.verde,
        ),
      ),
      const SizedBox(height: 16),
      _Calificaciones(puntajes: m.calificaciones),
      const SizedBox(height: 16),
      _Comentarios(opiniones: m.comentarios),
      const SizedBox(height: 24),
    ];
  }

  static String _nombreDelPeriodo(int dias) => switch (dias) {
        7 => 'Última semana',
        30 => 'Último mes',
        _ => 'Últimos $dias días',
      };
}

/// El nombre del evento en español. Lo que llega de la API es el enumerado del servidor.
String nombreDeEvento(String tipo) => switch (tipo) {
      'ABRIR_APP' => 'Abrir la aplicación',
      'VER_PRODUCTO' => 'Ver el historial de un producto',
      'BUSCAR' => 'Buscar',
      'FILTRAR' => 'Filtrar',
      'COMPARTIR' => 'Compartir un precio',
      'REGISTRAR_PRECIO' => 'Registrar un precio',
      'CORREGIR_PRECIO' => 'Corregir un precio propio',
      'BORRAR_PRECIO' => 'Borrar un precio propio',
      'CREAR_PRODUCTO' => 'Agregar un producto nuevo',
      'SEGUIR_PRODUCTO' => 'Marcar un producto como suyo',
      'ABRIR_AYUDA' => 'Abrir la ayuda',
      'ABRIR_WHATSAPP' => 'Escribirnos por WhatsApp',
      'INICIAR_SESION' => 'Iniciar sesión',
      'CREAR_CUENTA' => 'Crear cuenta',
      'DESCARGAR_INFORME' => 'Descargar el informe',
      _ => tipo,
    };

/// El nombre de la funcionalidad calificada, en español.
String nombreDeFuncionalidad(String clave) => switch (clave) {
      'consultar_precios' => 'Ver los precios de hoy',
      'buscar' => 'Buscar un producto',
      'historial' => 'Ver el historial de un producto',
      'facilidad' => 'Lo fácil que es usar la aplicación',
      'registrar_precio' => 'Registrar un precio',
      'compartir' => 'Compartir por WhatsApp',
      'mis_productos' => 'Marcar los productos propios',
      _ => clave,
    };

/// Dos paneles lado a lado, o uno encima del otro cuando la pantalla es angosta.
class _DosColumnas extends StatelessWidget {
  const _DosColumnas({required this.izquierda, required this.derecha});
  final Widget izquierda;
  final Widget derecha;

  @override
  Widget build(BuildContext context) {
    if (esPantallaAngosta(context)) {
      return Column(children: [izquierda, const SizedBox(height: 16), derecha]);
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: izquierda),
          const SizedBox(width: 16),
          Expanded(child: derecha),
        ],
      ),
    );
  }
}

/// Un panel con alto fijo, para que la gráfica tenga dónde dibujarse.
class _PanelAlto extends StatelessWidget {
  const _PanelAlto({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(height: 320, child: child);
}

class _Kpi extends StatelessWidget {
  const _Kpi({
    required this.titulo,
    required this.valor,
    required this.detalle,
    required this.color,
  });
  final String titulo;
  final String valor;
  final String detalle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 230,
      padding: const EdgeInsets.all(16),
      decoration: decoracionTarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo.toUpperCase(),
              style: const TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w800, color: Colores.apagado)),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(valor,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: color)),
          ),
          const SizedBox(height: 4),
          Text(detalle, style: const TextStyle(fontSize: 13, color: Colores.apagado)),
        ],
      ),
    );
  }
}

/// Cuántas acciones hubo cada día.
class _Actividad extends StatelessWidget {
  const _Actividad({required this.porDia});
  final List<Conteo> porDia;

  @override
  Widget build(BuildContext context) {
    if (porDia.isEmpty) {
      return const Panel(
        titulo: 'Actividad por día',
        subtitulo: 'Acciones registradas cada día.',
        expandido: true,
        hijo: Center(child: Text('Sin datos en este periodo.', style: TextStyle(color: Colores.apagado))),
      );
    }
    final maximo = porDia.map((d) => d.veces).reduce((a, b) => a > b ? a : b);
    // Con noventa días no caben noventa fechas: se rotula una de cada tantas.
    final cada = (porDia.length / 8).ceil().clamp(1, porDia.length);

    return Panel(
      titulo: 'Actividad por día',
      subtitulo: 'Acciones registradas cada día.',
      expandido: true,
      hijo: BarChart(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        BarChartData(
          maxY: maximo * 1.3,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (grupo, _, barra, _) => BarTooltipItem(
                '${_fecha(porDia[grupo.x].etiqueta)}\n${barra.toY.round()} acciones',
                const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 34,
                interval: maximo <= 4 ? 1 : null,
                getTitlesWidget: (valor, meta) => Text('${valor.round()}',
                    style: const TextStyle(fontSize: 11, color: Colores.apagado)),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                getTitlesWidget: (valor, meta) {
                  final i = valor.toInt();
                  if (i % cada != 0 || i >= porDia.length) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(_fecha(porDia[i].etiqueta),
                        style: const TextStyle(fontSize: 10, color: Colores.apagado)),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (final (i, dia) in porDia.indexed)
              BarChartGroupData(x: i, barRods: [
                BarChartRodData(
                  toY: dia.veces.toDouble(),
                  color: Colores.verde,
                  width: porDia.length > 40 ? 6 : 14,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ]),
          ],
        ),
      ),
    );
  }

  /// El servidor manda la fecha como "2026-10-17"; en la gráfica se ve "17 oct".
  static String _fecha(String iso) {
    final fecha = DateTime.tryParse(iso);
    return fecha == null ? iso : formatearDia(fecha);
  }
}

/// Una lista de "esto pasó tantas veces", con una barra proporcional.
class _ListaConteo extends StatelessWidget {
  const _ListaConteo({
    required this.titulo,
    required this.subtitulo,
    required this.datos,
    required this.color,
    this.vacio = 'Sin datos en este periodo.',
  });
  final String titulo;
  final String subtitulo;
  final List<Conteo> datos;
  final Color color;
  final String vacio;

  @override
  Widget build(BuildContext context) {
    if (datos.isEmpty) {
      return Panel(
        titulo: titulo,
        subtitulo: subtitulo,
        hijo: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Text(vacio, style: const TextStyle(color: Colores.apagado)),
        ),
      );
    }
    final maximo = datos.first.veces;
    return Panel(
      titulo: titulo,
      subtitulo: subtitulo,
      hijo: Column(
        children: [
          for (final dato in datos)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(dato.etiqueta,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                  Expanded(
                    flex: 4,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: maximo == 0 ? 0 : dato.veces / maximo,
                        minHeight: 10,
                        backgroundColor: Colores.borde,
                        color: color,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 48,
                    child: Text('${dato.veces}',
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Promedio de estrellas de cada funcionalidad.
class _Calificaciones extends StatelessWidget {
  const _Calificaciones({required this.puntajes});
  final List<Puntaje> puntajes;

  @override
  Widget build(BuildContext context) {
    return Panel(
      titulo: 'Cómo califican cada función',
      subtitulo: 'De 1 a 5 estrellas, según lo que la gente respondió en la aplicación.',
      hijo: puntajes.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text('Todavía nadie ha calificado nada.',
                  style: TextStyle(color: Colores.apagado)),
            )
          : Column(
              children: [
                for (final p in puntajes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(nombreDeFuncionalidad(p.funcionalidad),
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                        ),
                        _Estrellas(valor: p.promedio),
                        const SizedBox(width: 10),
                        Text(p.promedio.toStringAsFixed(1),
                            style: const TextStyle(fontWeight: FontWeight.w900)),
                        SizedBox(
                          width: 86,
                          child: Text('  (${p.votos} ${p.votos == 1 ? 'voto' : 'votos'})',
                              style: const TextStyle(fontSize: 12, color: Colores.apagado)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

class _Estrellas extends StatelessWidget {
  const _Estrellas({required this.valor});
  final double valor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            // La media estrella marca la diferencia entre un 3,4 y un 3,6, que es justo lo que
            // se quiere distinguir de un vistazo.
            valor >= i
                ? Icons.star_rounded
                : valor >= i - 0.5
                    ? Icons.star_half_rounded
                    : Icons.star_outline_rounded,
            size: 18,
            color: Colores.naranja,
          ),
      ],
    );
  }
}

/// Lo que la gente escribió, tal cual.
class _Comentarios extends StatelessWidget {
  const _Comentarios({required this.opiniones});
  final List<Opinion> opiniones;

  @override
  Widget build(BuildContext context) {
    return Panel(
      titulo: 'Lo que nos escribieron',
      subtitulo: 'Comentarios dejados junto a la calificación, del más reciente al más antiguo.',
      hijo: opiniones.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text('Todavía nadie ha dejado un comentario.',
                  style: TextStyle(color: Colores.apagado)),
            )
          : Column(
              children: [
                for (final o in opiniones)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: decoracionTarjeta(color: Colores.verdeSuave, border: Colores.verdeSuave),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _Estrellas(valor: o.estrellas.toDouble()),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(nombreDeFuncionalidad(o.funcionalidad),
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 12, fontWeight: FontWeight.w700, color: Colores.apagado)),
                            ),
                            Text(formatearDia(o.fecha),
                                style: const TextStyle(fontSize: 12, color: Colores.apagado)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(o.comentario, style: const TextStyle(fontSize: 15)),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.icono, required this.texto, this.accion});
  final IconData icono;
  final String texto;
  final VoidCallback? accion;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(icono, size: 48, color: Colores.apagado),
          const SizedBox(height: 12),
          Text(texto, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
          if (accion != null) ...[
            const SizedBox(height: 16),
            FilledButton(onPressed: accion, child: const Text('Reintentar')),
          ],
        ],
      ),
    );
  }
}
