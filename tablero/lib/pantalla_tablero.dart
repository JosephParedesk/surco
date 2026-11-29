import 'dart:async';
import 'dart:typed_data';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:tablero/domain/model/estadistica_producto.dart';
import 'package:tablero/domain/model/evento_uso.dart';
import 'package:tablero/domain/model/filtros.dart';
import 'package:tablero/domain/model/producto.dart';
import 'package:tablero/domain/model/rango_fechas.dart';
import 'package:tablero/domain/model/registro_precio.dart';
import 'package:tablero/domain/usecase/consultar_estadisticas.dart';
import 'package:tablero/estado/estado_precios.dart';
import 'package:tablero/ui/formatos.dart';
import 'package:tablero/ui/iconos_producto.dart';
import 'package:tablero/ui/tema.dart';
import 'package:tablero/ui/tendencia_visual.dart';
import 'package:tablero/ui/widgets/boton_chip.dart';
import 'package:tablero/ui/widgets/escoger_varias.dart';
import 'package:tablero/ui/widgets/indicadores.dart';
import 'package:tablero/ui/widgets/insignia_tendencia.dart';
import 'package:tablero/ui/widgets/minigrafica.dart';

import 'descargas.dart';

/// HU-10: tablero web con la estadística de los precios que reporta la comunidad.
class PantallaTablero extends StatefulWidget {
  const PantallaTablero({super.key, required this.estado});
  final EstadoPrecios estado;

  @override
  State<PantallaTablero> createState() => _PantallaTableroState();
}

class _PantallaTableroState extends State<PantallaTablero> {
  /// Cada cuánto se vuelve a consultar el servidor para ver lo que están registrando otras personas.
  static const _cadaCuanto = Duration(seconds: 20);

  /// Cuántos productos se pueden comparar a la vez en la misma línea de tiempo.
  static const _maximoComparar = 3;

  late Filtros _filtros;

  /// Cómo está ordenada la tabla y en qué sentido.
  OrdenTabla _orden = OrdenTabla.precio;
  bool _ascendente = false;

  final _buscador = TextEditingController();

  /// Fila elegida en la tabla, guardada como "idProducto-idUnidad" porque las estadísticas
  /// se vuelven a calcular en cada actualización.
  String? _fila;

  /// Productos marcados para comparar, en el mismo formato de clave.
  final _comparar = <String>{};

  Timer? _reloj;
  DateTime? _ultimaActualizacion;

  @override
  void initState() {
    super.initState();
    _filtros = Filtros(rango: RangoFechas.ultimoMes(widget.estado.ahora()));
    _ultimaActualizacion = widget.estado.ahora();
    _reloj = Timer.periodic(_cadaCuanto, (_) => _actualizar());
  }

  @override
  void dispose() {
    _reloj?.cancel();
    _buscador.dispose();
    super.dispose();
  }

  void _filtrar(Filtros nuevos) => setState(() => _filtros = nuevos);

  /// Lo que se está mirando, sin el "Viendo:" del principio.
  String get _resumenDeLosFiltros =>
      resumenDeFiltros(_filtros, _orden).replaceFirst('Viendo: ', '');

  void _ordenarPor(OrdenTabla orden) => setState(() {
        // Tocar la misma columna otra vez invierte el sentido.
        _ascendente = _orden == orden ? !_ascendente : false;
        _orden = orden;
      });

  Future<void> _actualizar() async {
    await widget.estado.actualizar();
    if (mounted) setState(() => _ultimaActualizacion = widget.estado.ahora());
  }

  Future<void> _escogerFechas() async {
    final ahora = widget.estado.ahora();
    final escogido = await showDateRangePicker(
      context: context,
      firstDate: DateTime(ahora.year - 1),
      lastDate: ahora,
      helpText: 'Escoja el periodo',
      saveText: 'Listo',
    );
    if (escogido != null) {
      _filtrar(_filtros.copiarCon(
          rango: RangoFechas.entre(escogido.start, escogido.end,
              nombre: 'Del ${formatearDia(escogido.start)} al ${formatearDia(escogido.end)}')));
    }
  }

  /// Pregunta qué hojas quiere y baja un libro de Excel con lo que está filtrado en pantalla.
  ///
  /// Antes se bajaba un CSV: texto pelado, sin colores ni título, y que además cada Excel partía
  /// en columnas de forma distinta. Ahora sale un .xlsx con el encabezado de la aplicación y, si
  /// se pide, el historial completo de reportes día por día.
  Future<void> _descargar(List<EstadisticaProducto> estadisticas) async {
    final escogidas = await showDialog<Set<HojaDescargada>>(
      context: context,
      builder: (context) => EscogerVarias<HojaDescargada>(
        titulo: '¿Qué quiere descargar?',
        ayuda: 'Se baja lo que está viendo ahora: $_resumenDeLosFiltros.',
        opciones: HojaDescargada.values,
        iniciales: const {HojaDescargada.resumen},
        etiqueta: (hoja) => hoja.titulo,
        detalle: (hoja) => hoja.ayuda,
        clave: (hoja) => 'descargar-${hoja.name}',
        aceptar: 'Descargar',
      ),
    );
    if (escogidas == null || escogidas.isEmpty) return;

    final estado = widget.estado;
    estado.uso.anotar(TipoEvento.descargarInforme, detalle: 'excel');
    final libro = armarXlsx(
      armarHojas(DatosParaDescargar(
        hojas: escogidas,
        filtros: _filtros,
        ahora: estado.ahora(),
        estadisticas: estadisticas,
        historial: estado.registrosFiltrados(_filtros),
        mapaDeCalor: estado.porProductoYMercado(filtros: _filtros),
        mercados: estado.catalogo.mercados,
      )),
      logo: await _logo(),
    );
    Descargas.archivo(
      nombreDeArchivo(_filtros, estado.ahora()),
      libro,
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );
  }

  /// El logo que va en la esquina de la hoja. Si no se puede leer el archivo, el libro sale igual,
  /// solo que sin imagen: no vale la pena dejar sin descarga a alguien por un adorno.
  Future<Uint8List?> _logo() async {
    try {
      return (await rootBundle.load('assets/images/logo_pequeno.png')).buffer.asUint8List();
    } on Object {
      return null;
    }
  }

  /// Pregunta qué secciones quiere en la hoja y manda a la impresora un documento hecho para el
  /// papel, no la pantalla.
  Future<void> _imprimir(List<EstadisticaProducto> estadisticas, EstadisticaProducto? seleccionada) async {
    final escogidas = await showDialog<Set<SeccionImpresa>>(
      context: context,
      builder: (context) => EscogerVarias<SeccionImpresa>(
        titulo: '¿Qué quiere imprimir?',
        ayuda: 'Se imprime una hoja hecha para el papel, no la pantalla.',
        opciones: SeccionImpresa.values,
        iniciales: const {SeccionImpresa.resumen, SeccionImpresa.tabla},
        etiqueta: (seccion) => seccion.titulo,
        clave: (seccion) => 'imprimir-${seccion.name}',
        aceptar: 'Imprimir',
      ),
    );
    if (escogidas == null || escogidas.isEmpty) return;

    final estado = widget.estado;
    estado.uso.anotar(TipoEvento.descargarInforme, detalle: 'impresión o PDF');
    Descargas.imprimirHtml(armarHtmlImpresion(DatosParaImprimir(
      secciones: escogidas,
      filtros: resumenDeFiltros(_filtros, _orden),
      ahora: estado.ahora(),
      estadisticas: estadisticas,
      seleccionada: seleccionada,
      porCategoria: estado.reportesPorCategoria(filtros: _filtros),
      porMercado: seleccionada == null
          ? const {}
          : estado.precioTipicoPorMercado(seleccionada.producto, seleccionada.unidad, filtros: _filtros),
      mapaDeCalor: estado.porProductoYMercado(filtros: _filtros),
      mercados: estado.catalogo.mercados,
      ultimos: estado.ultimosReportes(cuantos: 20, filtros: _filtros),
    )));
  }

  @override
  Widget build(BuildContext context) {
    final estado = widget.estado;
    final estadisticas = estado.estadisticas(filtros: _filtros, orden: _orden, ascendente: _ascendente);
    final seleccionada = estadisticas.isEmpty
        ? null
        : estadisticas.firstWhere((e) => _clave(e) == _fila, orElse: () => estadisticas.first);
    final comparadas = estadisticas.where((e) => _comparar.contains(_clave(e))).toList();

    final angosta = esPantallaAngosta(context);

    return ListView(
      key: const Key('tablero'),
      padding: EdgeInsets.fromLTRB(angosta ? 12 : 20, angosta ? 14 : 20, angosta ? 12 : 20, 28),
      children: [
        // En el celular el título va arriba y los botones debajo: en una sola línea no caben.
        Flex(
          direction: angosta ? Axis.vertical : Axis.horizontal,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Titulo(angosta: angosta, expandido: !angosta),
            if (angosta) const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (estadisticas.isNotEmpty) ...[
                  OutlinedButton.icon(
                    key: const Key('abrir-descargar'),
                    onPressed: () => _descargar(estadisticas),
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Descargar Excel'),
                  ),
                  OutlinedButton.icon(
                    key: const Key('abrir-imprimir'),
                    onPressed: () => _imprimir(estadisticas, seleccionada),
                    icon: const Icon(Icons.print_rounded, size: 18),
                    label: const Text('Imprimir'),
                  ),
                ],
                _EnVivo(desde: _ultimaActualizacion, alActualizar: _actualizar),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        _BarraFiltros(
          estado: estado,
          filtros: _filtros,
          buscador: _buscador,
          orden: _orden,
          ascendente: _ascendente,
          onFiltrar: _filtrar,
          onOrdenar: _ordenarPor,
          onEscogerFechas: _escogerFechas,
          onLimpiar: () {
            _buscador.clear();
            _filtrar(Filtros(rango: _filtros.rango));
          },
        ),
        const SizedBox(height: 20),
        if (seleccionada == null)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Text('No hay precios reportados en esta categoría dentro del periodo escogido.',
                textAlign: TextAlign.center),
          )
        else ...[
          _Aparece(child: _Resumen(estado: estado, filtros: _filtros, estadisticas: estadisticas)),
          const SizedBox(height: 16),
          // Rejilla: dos paneles por fila, como en cualquier tablero de indicadores.
          _Aparece(
              child: _Fila(children: [
            (3, _GraficaPromedios(estadisticas: estadisticas)),
            (2, _GraficaCategorias(estado: estado, filtros: _filtros)),
          ])),
          const SizedBox(height: 16),
          _Aparece(
              child: _Fila(children: [
            (1, _Actividad(estado: estado, filtros: _filtros)),
            (
              1,
              _Evolucion(
                estado: estado,
                filtros: _filtros,
                series: comparadas.isEmpty ? [seleccionada] : comparadas,
                comparando: comparadas.isNotEmpty,
              )
            ),
          ])),
          const SizedBox(height: 16),
          _Aparece(
              child: _Fila(children: [
            (1, _PorMercado(estado: estado, estadistica: seleccionada, filtros: _filtros)),
            (1, _Tendencias(estadisticas: estadisticas)),
          ])),
          const SizedBox(height: 16),
          _Aparece(child: _MapaDeCalor(estado: estado, filtros: _filtros)),
          const SizedBox(height: 16),
          _Tabla(
            estado: estado,
            estadisticas: estadisticas,
            seleccionada: seleccionada,
            comparar: _comparar,
            filtros: _filtros,
            orden: _orden,
            ascendente: _ascendente,
            onOrdenar: _ordenarPor,
            onSeleccionar: (e) => setState(() => _fila = _clave(e)),
            onComparar: (e) => setState(() {
              final clave = _clave(e);
              if (!_comparar.remove(clave) && _comparar.length < _maximoComparar) _comparar.add(clave);
            }),
          ),
          const SizedBox(height: 16),
          _EnTiempoReal(estado: estado, filtros: _filtros),
        ],
      ],
    );
  }

  static String _clave(EstadisticaProducto e) => '${e.producto.id}-${e.unidad.id}';
}

/// Una fila de paneles del mismo alto, repartidos según el peso de cada uno.
class _Fila extends StatelessWidget {
  const _Fila({required this.children});
  final List<(int, Widget)> children;

  /// Alto de una fila de paneles: suficiente para una gráfica sin que la página crezca de más.
  static const alto = 340.0;

  /// Alto de cada panel cuando van apilados: un poco menos, porque hay que bajar para verlos.
  static const altoApilado = 300.0;

  @override
  Widget build(BuildContext context) {
    // En un celular dos gráficas lado a lado quedan de 170 px cada una: ilegibles. Se apilan.
    if (esPantallaAngosta(context)) {
      return Column(
        children: [
          for (final (i, (_, panel)) in children.indexed) ...[
            if (i > 0) const SizedBox(height: 16),
            SizedBox(height: altoApilado, child: panel),
          ],
        ],
      );
    }
    return SizedBox(
      height: alto,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, (peso, panel)) in children.indexed) ...[
            if (i > 0) const SizedBox(width: 16),
            Expanded(flex: peso, child: panel),
          ],
        ],
      ),
    );
  }
}

/// El título de la página. Aparte, porque en el celular no va dentro de un Expanded.
class _Titulo extends StatelessWidget {
  const _Titulo({required this.angosta, required this.expandido});
  final bool angosta;
  final bool expandido;

  @override
  Widget build(BuildContext context) {
    final texto = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Tablero de precios',
            style: TextStyle(fontSize: angosta ? 23 : 28, fontWeight: FontWeight.w900)),
        const Text('Resumen de todo lo que ha reportado la comunidad.',
            style: TextStyle(color: Colores.apagado)),
      ],
    );
    return expandido ? Expanded(child: texto) : texto;
  }
}

/// Todos los filtros del tablero en un solo sitio: categoría, periodo, mercado, unidad, búsqueda,
/// frescura del dato y orden de la tabla. Lo que se escoja aquí lo respetan todos los paneles.
class _BarraFiltros extends StatefulWidget {
  const _BarraFiltros({
    required this.estado,
    required this.filtros,
    required this.buscador,
    required this.orden,
    required this.ascendente,
    required this.onFiltrar,
    required this.onOrdenar,
    required this.onEscogerFechas,
    required this.onLimpiar,
  });

  final EstadoPrecios estado;
  final Filtros filtros;
  final TextEditingController buscador;
  final OrdenTabla orden;
  final bool ascendente;
  final ValueChanged<Filtros> onFiltrar;
  final ValueChanged<OrdenTabla> onOrdenar;
  final VoidCallback onEscogerFechas;
  final VoidCallback onLimpiar;

  @override
  State<_BarraFiltros> createState() => _BarraFiltrosState();
}

class _BarraFiltrosState extends State<_BarraFiltros> {
  /// La barra arranca cerrada: así el tablero se ve completo al entrar y los filtros no estorban.
  bool _abierta = false;

  /// Cuántos filtros están puestos, sin contar el periodo (que siempre tiene alguno).
  int get _cuantos => [
        widget.filtros.categoria != null,
        widget.filtros.mercado != null,
        widget.filtros.unidad != null,
        widget.filtros.texto.trim().isNotEmpty,
        widget.filtros.soloRecientes,
      ].where((puesto) => puesto).length;

  @override
  Widget build(BuildContext context) {
    final estado = widget.estado;
    final filtros = widget.filtros;
    final onFiltrar = widget.onFiltrar;
    final catalogo = estado.catalogo;
    return AnimatedSize(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: Container(
        padding: EdgeInsets.fromLTRB(16, 12, 16, _abierta ? 16 : 12),
        decoration: decoracionTarjeta(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cerrada se ve solo el botón y el resumen de lo que está filtrado.
            Row(
              children: [
                _BotonFiltros(
                  abierta: _abierta,
                  cuantos: _cuantos,
                  onTap: () => setState(() => _abierta = !_abierta),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    _resumen(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colores.apagado, fontSize: 13),
                  ),
                ),
                if (!filtros.sinRecortes)
                  TextButton.icon(
                    onPressed: widget.onLimpiar,
                    icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
                    label: const Text('Quitar filtros'),
                  ),
              ],
            ),
            if (_abierta) ...[
              const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider(height: 1)),
              // En Wrap y no en Row: en una ventana angosta los controles bajan de renglón en vez de
              // salirse de la pantalla.
              Wrap(
                spacing: 12,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 240,
                    child: TextField(
                      key: const Key('buscar-producto'),
                      controller: widget.buscador,
                      onChanged: (texto) => onFiltrar(filtros.copiarCon(texto: texto)),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Buscar un producto…',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        suffixIcon: widget.buscador.text.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  widget.buscador.clear();
                                  onFiltrar(filtros.copiarCon(texto: ''));
                                },
                              ),
                      ),
                    ),
                  ),
                  // Dejar fuera lo que nadie reporta hace más de una semana.
                  FilterChip(
                    key: const Key('solo-recientes'),
                    selected: filtros.soloRecientes,
                    onSelected: (valor) => onFiltrar(filtros.copiarCon(soloRecientes: valor)),
                    avatar: Icon(Icons.bolt_rounded,
                        size: 18, color: filtros.soloRecientes ? Colors.white : Colores.apagado),
                    label: const Text('Solo datos de la última semana'),
                    showCheckmark: false,
                    selectedColor: Colores.verde,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: filtros.soloRecientes ? Colors.white : Colores.texto,
                    ),
                  ),
                ],
              ),
              _Renglon(titulo: 'Categoría', children: [
            BotonChip(
              label: 'Todas',
              icono: figuraDeTodas,
              selected: filtros.categoria == null,
              onTap: () => onFiltrar(filtros.copiarCon(limpiarCategoria: true)),
            ),
            for (final categoria in catalogo.categorias)
              BotonChip(
                key: Key('categoria-${categoria.id}'),
                label: categoria.nombre,
                icono: figuraDeCategoria(categoria),
                selected: filtros.categoria?.id == categoria.id,
                onTap: () => onFiltrar(filtros.categoria?.id == categoria.id
                    ? filtros.copiarCon(limpiarCategoria: true)
                    : filtros.copiarCon(categoria: categoria)),
              ),
          ]),
              // Los precios de hace un mes no sirven para decidir hoy.
              _Renglon(titulo: 'Periodo', children: [
            for (final rango in [
              RangoFechas.ultimaSemana(estado.ahora()),
              RangoFechas.ultimoMes(estado.ahora()),
              RangoFechas.todo,
            ])
              BotonChip(
                key: Key('rango-${rango.nombre}'),
                label: rango.nombre,
                icono: (Icons.calendar_today_rounded, Colores.apagado),
                selected: filtros.rango.nombre == rango.nombre,
                onTap: () => onFiltrar(filtros.copiarCon(rango: rango)),
              ),
            BotonChip(
              label: filtros.rango.nombre.startsWith('Del ') ? filtros.rango.nombre : 'Escoger fechas…',
              icono: (Icons.date_range_rounded, Colores.apagado),
              selected: filtros.rango.nombre.startsWith('Del '),
              onTap: widget.onEscogerFechas,
            ),
          ]),
              _Renglon(titulo: 'Mercado', children: [
            BotonChip(
              label: 'Todos',
              icono: (Icons.storefront_rounded, Colores.apagado),
              selected: filtros.mercado == null,
              onTap: () => onFiltrar(filtros.copiarCon(limpiarMercado: true)),
            ),
            for (final mercado in catalogo.mercados)
              BotonChip(
                key: Key('mercado-${mercado.id}'),
                label: mercado.nombre,
                icono: (Icons.storefront_rounded, Colores.verde),
                selected: filtros.mercado?.id == mercado.id,
                onTap: () => onFiltrar(filtros.mercado?.id == mercado.id
                    ? filtros.copiarCon(limpiarMercado: true)
                    : filtros.copiarCon(mercado: mercado)),
              ),
          ]),
              _Renglon(titulo: 'Unidad', children: [
            BotonChip(
              label: 'Todas',
              icono: (Icons.scale_rounded, Colores.apagado),
              selected: filtros.unidad == null,
              onTap: () => onFiltrar(filtros.copiarCon(limpiarUnidad: true)),
            ),
            for (final unidad in catalogo.unidades)
              BotonChip(
                key: Key('unidad-${unidad.id}'),
                label: unidad.plural,
                icono: figuraDeUnidad(unidad),
                selected: filtros.unidad?.id == unidad.id,
                onTap: () => onFiltrar(filtros.unidad?.id == unidad.id
                    ? filtros.copiarCon(limpiarUnidad: true)
                    : filtros.copiarCon(unidad: unidad)),
              ),
          ]),
              _Renglon(titulo: 'Ordenar por', children: [
                for (final criterio in OrdenTabla.values)
                  BotonChip(
                    key: Key('orden-${criterio.name}'),
                    label: criterio.etiqueta,
                    icono: (
                      widget.orden == criterio
                          ? (widget.ascendente ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded)
                          : Icons.swap_vert_rounded,
                      Colores.apagado
                    ),
                    selected: widget.orden == criterio,
                    onTap: () => widget.onOrdenar(criterio),
                  ),
              ]),
            ],
          ],
        ),
      ),
    );
  }

  /// Lo que dice la barra cuando está cerrada: qué se está mirando, en una línea.
  String _resumen() => resumenDeFiltros(widget.filtros, widget.orden);
}

/// Qué se está mirando, en una línea. Lo usan la barra de filtros y el encabezado de la hoja que
/// se imprime, para que digan exactamente lo mismo.
String resumenDeFiltros(Filtros filtros, OrdenTabla orden) {
  final partes = <String>[
    filtros.rango.nombre.toLowerCase(),
    if (filtros.categoria != null) filtros.categoria!.nombre.toLowerCase(),
    if (filtros.mercado != null) filtros.mercado!.nombre,
    if (filtros.unidad != null) 'por ${filtros.unidad!.singular}',
    if (filtros.texto.trim().isNotEmpty) '"${filtros.texto.trim()}"',
    if (filtros.soloRecientes) 'solo lo de esta semana',
    'ordenado por ${orden.etiqueta.toLowerCase()}',
  ];
  return 'Viendo: ${partes.join(' · ')}';
}

/// El botón que abre y cierra los filtros, con el número de los que están puestos.
class _BotonFiltros extends StatelessWidget {
  const _BotonFiltros({required this.abierta, required this.cuantos, required this.onTap});
  final bool abierta;
  final int cuantos;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activo = abierta || cuantos > 0;
    return Material(
      color: activo ? Colores.verde : Colors.white,
      shape: StadiumBorder(side: BorderSide(color: activo ? Colores.verde : Colores.borde, width: 1.5)),
      child: InkWell(
        key: const Key('abrir-filtros'),
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.tune_rounded, size: 18, color: activo ? Colors.white : Colores.texto),
              const SizedBox(width: 8),
              Text('Filtros',
                  style: TextStyle(fontWeight: FontWeight.w800, color: activo ? Colors.white : Colores.texto)),
              if (cuantos > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                  child: Text('$cuantos',
                      style: const TextStyle(
                          color: Colores.verdeOscuro, fontWeight: FontWeight.w900, fontSize: 12)),
                ),
              ],
              const SizedBox(width: 6),
              // La flecha gira al abrir y cerrar.
              AnimatedRotation(
                turns: abierta ? 0.5 : 0,
                duration: const Duration(milliseconds: 220),
                child: Icon(Icons.expand_more_rounded,
                    size: 20, color: activo ? Colors.white : Colores.apagado),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Un renglón de la barra de filtros: su título a la izquierda y los chips al lado.
class _Renglon extends StatelessWidget {
  const _Renglon({required this.titulo, required this.children});
  final String titulo;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(titulo.toUpperCase(),
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colores.apagado)),
          ),
          Expanded(child: FilaChips(children: children)),
        ],
      ),
    );
  }
}

/// Aviso de que el tablero se actualiza solo, con la hora de la última consulta.
class _EnVivo extends StatelessWidget {
  const _EnVivo({required this.desde, required this.alActualizar});
  final DateTime? desde;
  final VoidCallback alActualizar;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Flexible: en una pantalla angosta el aviso cede ancho antes que desbordarse.
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: Colores.verdeSuave, borderRadius: BorderRadius.circular(20)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(color: Colores.verde, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    desde == null ? 'En vivo' : 'En vivo · ${formatearHora(desde!)}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colores.verdeOscuro, fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ),
        IconButton(
          onPressed: alActualizar,
          icon: const Icon(Icons.refresh_rounded),
          visualDensity: VisualDensity.compact,
          color: Colores.verdeOscuro,
          tooltip: 'Actualizar ahora',
        ),
      ],
    );
  }
}

/// Las preguntas que más se hacen: qué está caro, qué está barato y dónde conviene comparar.
class _Resumen extends StatelessWidget {
  const _Resumen({required this.estado, required this.filtros, required this.estadisticas});
  final EstadoPrecios estado;
  final Filtros filtros;
  final List<EstadisticaProducto> estadisticas;

  @override
  Widget build(BuildContext context) {
    // La tabla puede venir ordenada por cualquier columna, así que el más caro se busca aparte.
    final porPrecio = [...estadisticas]..sort((a, b) => b.precioTipico.compareTo(a.precioTipico));
    final masCaro = porPrecio.first;
    final masBarato = porPrecio.last;
    final masVariable = estado.masVariable(filtros: filtros)!;
    final reportes = estadisticas.fold(0, (total, e) => total + e.reportes);
    final personas = estadisticas.fold(0, (total, e) => total + e.reportantes);
    final deLaCategoria =
        filtros.categoria == null ? '' : ' de ${filtros.categoria!.nombre.toLowerCase()}';

    return LayoutBuilder(builder: (context, restricciones) {
      final ancho = switch (restricciones.maxWidth) {
        >= 1000 => (restricciones.maxWidth - 3 * 14) / 4,
        // En un celular cada tarjeta ocupa el ancho completo: media tarjeta no se lee mejor.
        < anchoDeDosPaneles => restricciones.maxWidth,
        _ => 252.0,
      };
      return Wrap(
        spacing: 14,
        runSpacing: 14,
        children: [
          _Tarjeta(
            ancho: ancho,
            titulo: 'Lo más caro$deLaCategoria',
            valor: formatearPrecio(masCaro.precioTipico),
            numero: masCaro.precioTipico,
            formato: (n) => formatearPrecio(n.round()),
            detalle: '${masCaro.producto.nombre}, por ${masCaro.unidad.singular}',
            color: Colores.naranja,
          ),
          _Tarjeta(
            ancho: ancho,
            titulo: 'Lo más barato$deLaCategoria',
            valor: formatearPrecio(masBarato.precioTipico),
            numero: masBarato.precioTipico,
            formato: (n) => formatearPrecio(n.round()),
            detalle: '${masBarato.producto.nombre}, por ${masBarato.unidad.singular}',
            color: Colores.verdeOscuro,
          ),
          _Tarjeta(
            ancho: ancho,
            titulo: 'El que más varía',
            valor: formatearPrecio(masVariable.diferencia),
            numero: masVariable.diferencia,
            formato: (n) => formatearPrecio(n.round()),
            detalle: '${masVariable.producto.nombre}: de '
                '${formatearPrecio(masVariable.masBarato.precio)} a ${formatearPrecio(masVariable.masCaro.precio)}',
            color: Colores.verde,
          ),
          _Tarjeta(
            ancho: ancho,
            titulo: 'Precios reportados',
            valor: '$reportes',
            numero: reportes,
            formato: (n) => '${n.round()}',
            detalle: '${estadisticas.length} productos · $personas reportes de personas distintas',
            color: Colores.texto,
          ),
        ],
      );
    });
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({
    required this.ancho,
    required this.titulo,
    required this.valor,
    required this.detalle,
    required this.color,
    this.numero,
    this.formato,
  });
  final double ancho;
  final String titulo;
  final String valor;
  final String detalle;
  final Color color;

  /// Si se indica, el valor cuenta hasta este número en vez de aparecer de golpe.
  final num? numero;
  final String Function(num)? formato;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      width: ancho,
      padding: const EdgeInsets.all(16),
      decoration: decoracionTarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo.toUpperCase(),
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colores.apagado)),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: numero == null
                ? Text(valor, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: color))
                : _NumeroAnimado(
                    valor: numero!,
                    formato: formato!,
                    estilo: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: color),
                  ),
          ),
          const SizedBox(height: 4),
          Text(detalle, style: const TextStyle(fontSize: 13, color: Colores.apagado)),
        ],
      ),
    );
  }
}

/// Barras con el precio típico de cada producto, del más caro al más barato.
class _GraficaPromedios extends StatelessWidget {
  const _GraficaPromedios({required this.estadisticas});
  final List<EstadisticaProducto> estadisticas;

  @override
  Widget build(BuildContext context) {
    final visibles = estadisticas.take(8).toList();
    final maximo = visibles.map((e) => e.masCaro.precio).reduce((a, b) => a > b ? a : b).toDouble();

    return Panel(
      titulo: 'Precio por producto',
      subtitulo: 'La franja clara va del precio más bajo al más alto reportado.',
      expandido: true,
      hijo: BarChart(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        BarChartData(
          maxY: maximo * 1.2,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (grupo, _, _, _) {
                final e = visibles[grupo.x];
                return BarTooltipItem(
                  '${e.producto.nombre} (${e.unidad.singular})\n'
                  '${e.pocosReportes ? 'mediana' : 'promedio'} ${formatearPrecio(e.precioTipico)}\n'
                  'entre ${formatearPrecio(e.masBarato.precio)} y ${formatearPrecio(e.masCaro.precio)}',
                  const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 54,
                getTitlesWidget: (valor, meta) =>
                    Text(formatearPrecioCorto(valor), style: const TextStyle(fontSize: 11, color: Colores.apagado)),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 48,
                getTitlesWidget: (valor, meta) {
                  final producto = visibles[valor.toInt()].producto;
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      children: [
                        IconoProducto(producto: producto, tamano: 18),
                        Text(producto.nombre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 10, color: Colores.apagado)),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < visibles.length; i++)
              BarChartGroupData(
                x: i,
                showingTooltipIndicators: const [],
                barRods: [
                  BarChartRodData(
                    toY: visibles[i].precioTipico.toDouble(),
                    color: Colores.verde,
                    width: 26,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                    // El rango muestra de un vistazo qué tanto cambia el precio del producto.
                    backDrawRodData: BackgroundBarChartRodData(
                      show: true,
                      fromY: visibles[i].masBarato.precio.toDouble(),
                      toY: visibles[i].masCaro.precio.toDouble(),
                      color: Colores.verdeSuave,
                    ),
                  ),
                ],
              ),
          ],
          // La cifra encima de cada barra: no hay que adivinar leyendo el eje.
          extraLinesData: const ExtraLinesData(),
        ),
      ),
    );
  }
}

/// Reparto de los reportes por categoría: de qué está hablando la comunidad.
class _GraficaCategorias extends StatelessWidget {
  const _GraficaCategorias({required this.estado, required this.filtros});
  final EstadoPrecios estado;
  final Filtros filtros;

  static const _colores = [Colores.verde, Colores.naranja, Colores.verdeOscuro, Color(0xFF8D6E63), Color(0xFF5C6BC0)];

  @override
  Widget build(BuildContext context) {
    final conteo = estado.reportesPorCategoria(filtros: filtros).entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = conteo.fold(0, (suma, e) => suma + e.value);

    return Panel(
      titulo: 'Reportes por categoría',
      subtitulo: 'De qué productos habla más la comunidad.',
      expandido: true,
      hijo: Row(
        children: [
          SizedBox(
            width: 150,
            child: PieChart(
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              PieChartData(
                centerSpaceRadius: 38,
                sectionsSpace: 2,
                sections: [
                  for (final (i, entrada) in conteo.indexed)
                    PieChartSectionData(
                      value: entrada.value.toDouble(),
                      color: _colores[i % _colores.length],
                      radius: 32,
                      title: '${(entrada.value * 100 / total).round()}%',
                      titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ListView(
              children: [
                for (final (i, entrada) in conteo.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: _colores[i % _colores.length],
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Row(
                            children: [
                              Icon(figuraDeCategoria(entrada.key).$1,
                                  size: 16, color: figuraDeCategoria(entrada.key).$2),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(entrada.key.nombre, maxLines: 1, overflow: TextOverflow.ellipsis),
                              ),
                            ],
                          ),
                        ),
                        Text('${entrada.value}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Cuántos precios se reportan cada día: si la comunidad está usando la plataforma o no.
class _Actividad extends StatelessWidget {
  const _Actividad({required this.estado, required this.filtros});
  final EstadoPrecios estado;
  final Filtros filtros;

  @override
  Widget build(BuildContext context) {
    final dias = estado.reportesPorDia(dias: 14, filtros: filtros);
    final maximo = dias.map((d) => d.reportes).reduce((a, b) => a > b ? a : b);

    return Panel(
      titulo: 'Actividad de los últimos 14 días',
      subtitulo: 'Precios reportados por día.',
      expandido: true,
      hijo: BarChart(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        BarChartData(
          maxY: (maximo == 0 ? 1 : maximo) * 1.3,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (grupo, _, barra, _) => BarTooltipItem(
                '${formatearDia(dias[grupo.x].dia)}\n${barra.toY.round()} precios',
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
                reservedSize: 28,
                interval: maximo <= 4 ? 1 : null,
                getTitlesWidget: (valor, meta) =>
                    Text('${valor.round()}', style: const TextStyle(fontSize: 11, color: Colores.apagado)),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                getTitlesWidget: (valor, meta) {
                  // Con 14 días no caben todas las fechas: se rotula una sí y una no.
                  if (valor.toInt().isOdd) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(formatearDia(dias[valor.toInt()].dia),
                        style: const TextStyle(fontSize: 10, color: Colores.apagado)),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (final (i, dia) in dias.indexed)
              BarChartGroupData(x: i, barRods: [
                BarChartRodData(
                  toY: dia.reportes.toDouble(),
                  color: dia.reportes == 0 ? Colores.borde : Colores.verde,
                  width: 14,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ]),
          ],
        ),
      ),
    );
  }
}

/// Cómo ha cambiado día a día el precio de uno o de varios productos.
class _Evolucion extends StatelessWidget {
  const _Evolucion({
    required this.estado,
    required this.filtros,
    required this.series,
    required this.comparando,
  });
  final EstadoPrecios estado;
  final Filtros filtros;
  final List<EstadisticaProducto> series;
  final bool comparando;

  /// Un color y un trazo distintos por serie: el trazo se ve aunque no se distingan los colores.
  static const _colores = [Colores.verde, Colores.naranja, Color(0xFF5C6BC0)];
  static const _trazos = [null, [8.0, 4.0], [2.0, 3.0]];

  @override
  Widget build(BuildContext context) {
    final datos = [
      for (final estadistica in series)
        (estadistica, estado.serieDiaria(estadistica.producto, estadistica.unidad, filtros: filtros)),
    ];
    final conHistoria = datos.where((d) => d.$2.length >= 2).toList();
    final titulo = comparando
        ? 'Comparación de ${series.length} productos'
        : '${series.first.producto.nombre}: cómo ha cambiado';
    const subtitulo = 'Precio por día. Marque hasta tres productos en la tabla para compararlos.';

    if (conHistoria.isEmpty) {
      return const Panel(
        titulo: 'Cómo ha cambiado el precio',
        subtitulo: subtitulo,
        expandido: true,
        hijo: Center(
          child: Text('Hace falta más de un día con precios para dibujar la línea.',
              textAlign: TextAlign.center, style: TextStyle(color: Colores.apagado)),
        ),
      );
    }

    // Todas las series comparten el eje de días del periodo visible.
    final dias = <DateTime>{for (final d in conHistoria) ...d.$2.map((p) => p.dia)}.toList()..sort();
    final valores = conHistoria.expand((d) => d.$2.map((p) => p.promedio)).toList();
    final minimo = valores.reduce((a, b) => a < b ? a : b).toDouble();
    final maximo = valores.reduce((a, b) => a > b ? a : b).toDouble();
    final margen = (maximo - minimo) * 0.2 + 1;

    return Panel(
      titulo: titulo,
      subtitulo: subtitulo,
      expandido: true,
      hijo: Column(
        children: [
          if (comparando)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Wrap(
                spacing: 14,
                children: [
                  for (final (i, dato) in conHistoria.indexed)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(width: 16, height: 3, color: _colores[i % _colores.length]),
                        const SizedBox(width: 6),
                        IconoProducto(producto: dato.$1.producto, tamano: 14),
                        const SizedBox(width: 4),
                        Text(dato.$1.producto.nombre,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      ],
                    ),
                ],
              ),
            ),
          Expanded(
            child: LineChart(
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              LineChartData(
                minY: minimo - margen,
                maxY: maximo + margen,
                gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => const FlLine(color: Colores.borde, strokeWidth: 1)),
                borderData: FlBorderData(show: false),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipItems: (puntos) => [
                      for (final punto in puntos)
                        LineTooltipItem(
                          '${conHistoria[punto.barIndex].$1.producto.nombre}\n'
                          '${formatearDia(dias[punto.x.toInt()])}: ${formatearPrecio(punto.y.round())}',
                          const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
                        ),
                    ],
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 54,
                      getTitlesWidget: (valor, meta) => Text(formatearPrecioCorto(valor),
                          style: const TextStyle(fontSize: 11, color: Colores.apagado)),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      interval: (dias.length / 6).ceilToDouble(),
                      getTitlesWidget: (valor, meta) {
                        final i = valor.toInt();
                        if (i < 0 || i >= dias.length) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(formatearDia(dias[i]),
                              style: const TextStyle(fontSize: 10, color: Colores.apagado)),
                        );
                      },
                    ),
                  ),
                ),
                lineBarsData: [
                  for (final (i, dato) in conHistoria.indexed)
                    LineChartBarData(
                      spots: [
                        for (final punto in dato.$2)
                          FlSpot(dias.indexOf(punto.dia).toDouble(), punto.promedio.toDouble()),
                      ],
                      color: _colores[i % _colores.length],
                      barWidth: 3,
                      isCurved: true,
                      dashArray: _trazos[i % _trazos.length]?.map((e) => e.toInt()).toList(),
                      belowBarData: BarAreaData(
                        show: conHistoria.length == 1,
                        color: Colores.verdeSuave,
                      ),
                      dotData: FlDotData(show: dato.$2.length <= 20),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dónde se paga mejor el producto elegido.
class _PorMercado extends StatelessWidget {
  const _PorMercado({required this.estado, required this.estadistica, required this.filtros});
  final EstadoPrecios estado;
  final EstadisticaProducto estadistica;
  final Filtros filtros;

  @override
  Widget build(BuildContext context) {
    final precios =
        estado.precioTipicoPorMercado(estadistica.producto, estadistica.unidad, filtros: filtros).entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maximo = precios.map((e) => e.value).reduce((a, b) => a > b ? a : b);

    return Panel(
      titulo: '${estadistica.producto.nombre}: dónde se paga mejor',
      subtitulo: 'Precio típico por mercado, por ${estadistica.unidad.singular}.',
      expandido: true,
      hijo: ListView(
        children: [
          for (final entrada in precios)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 190,
                    child: Text(entrada.key.nombre, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: entrada.value / maximo),
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOutCubic,
                        builder: (context, valor, _) => LinearProgressIndicator(
                          value: valor,
                          minHeight: 18,
                          backgroundColor: Colores.borde,
                          color: Colores.verde,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 96,
                    child: Text(formatearPrecio(entrada.value),
                        textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Cuántos productos subieron, bajaron o siguen igual en su último reporte.
class _Tendencias extends StatelessWidget {
  const _Tendencias({required this.estadisticas});
  final List<EstadisticaProducto> estadisticas;

  @override
  Widget build(BuildContext context) {
    final conteo = <Tendencia, int>{for (final t in Tendencia.values) t: 0};
    for (final estadistica in estadisticas) {
      conteo.update(estadistica.ultimo.tendencia, (n) => n + 1);
    }

    return Panel(
      titulo: 'Cómo viene el precio',
      subtitulo: 'Según el último reporte de cada producto.',
      expandido: true,
      hijo: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final tendencia in Tendencia.values)
            Row(
              children: [
                Icon(tendencia.icon, color: colorTendencia(tendencia)),
                const SizedBox(width: 10),
                SizedBox(width: 70, child: Text(tendencia.label, style: const TextStyle(fontWeight: FontWeight.w700))),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(
                          begin: 0, end: estadisticas.isEmpty ? 0 : conteo[tendencia]! / estadisticas.length),
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOutCubic,
                      builder: (context, valor, _) => LinearProgressIndicator(
                        value: valor,
                        minHeight: 16,
                        backgroundColor: Colores.borde,
                        color: colorTendencia(tendencia),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text('${conteo[tendencia]}', style: const TextStyle(fontWeight: FontWeight.w800)),
              ],
            ),
        ],
      ),
    );
  }
}

/// Mapa de calor: cada producto en cada mercado, coloreado de barato a caro.
///
/// Responde de un vistazo "¿dónde conviene vender o comprar cada cosa?".
class _MapaDeCalor extends StatelessWidget {
  const _MapaDeCalor({required this.estado, required this.filtros});
  final EstadoPrecios estado;
  final Filtros filtros;

  @override
  Widget build(BuildContext context) {
    final mapa = estado.porProductoYMercado(filtros: filtros);
    final mercados = estado.catalogo.mercados;

    return Panel(
      titulo: 'Dónde está más barato cada producto',
      subtitulo: 'Verde: el mercado más barato de esa fila. Naranja: el más caro. El número es el precio típico.',
      hijo: _Desplazable(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const SizedBox(width: 200),
                for (final mercado in mercados)
                  SizedBox(
                    width: 150,
                    child: Text(mercado.nombre,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            for (final fila in mapa.keys.take(10)) _FilaCalor(fila: fila, precios: mapa[fila]!, mercados: mercados),
          ],
        ),
      ),
    );
  }
}

class _FilaCalor extends StatelessWidget {
  const _FilaCalor({required this.fila, required this.precios, required this.mercados});
  final EstadisticaProducto fila;
  final Map<Mercado, int> precios;
  final List<Mercado> mercados;

  @override
  Widget build(BuildContext context) {
    final valores = precios.values.toList();
    final minimo = valores.reduce((a, b) => a < b ? a : b);
    final maximo = valores.reduce((a, b) => a > b ? a : b);

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 200,
            child: Row(
              children: [
                IconoProducto(producto: fila.producto, tamano: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('${fila.producto.nombre} (${fila.unidad.singular})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
          for (final mercado in mercados)
            AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOut,
              width: 146,
              height: 38,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: _color(precios[mercado], minimo, maximo),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: precios[mercado] == null
                  ? const Text('sin datos', style: TextStyle(fontSize: 11, color: Colores.apagado))
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // El símbolo repite lo que dice el color, para quien no distingue verde de naranja.
                        if (precios[mercado] == minimo && minimo != maximo)
                          const Text('↓ ', style: TextStyle(fontWeight: FontWeight.w900, color: Colores.verdeOscuro)),
                        if (precios[mercado] == maximo && minimo != maximo)
                          const Text('↑ ', style: TextStyle(fontWeight: FontWeight.w900, color: Colores.naranja)),
                        Text(formatearPrecio(precios[mercado]!),
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                      ],
                    ),
            ),
        ],
      ),
    );
  }

  /// Verde donde está más barato, naranja donde está más caro, y en medio el degradado.
  static Color _color(int? precio, int minimo, int maximo) {
    if (precio == null) return const Color(0xFFF2F0EB);
    if (minimo == maximo) return Colores.verdeSuave;
    final posicion = (precio - minimo) / (maximo - minimo);
    return Color.lerp(Colores.verdeSuave, Colores.naranjaSuave, posicion)!;
  }
}

/// Tabla estadística: una fila por producto y unidad de venta.
class _Tabla extends StatelessWidget {
  const _Tabla({
    required this.estado,
    required this.estadisticas,
    required this.seleccionada,
    required this.comparar,
    required this.filtros,
    required this.orden,
    required this.ascendente,
    required this.onOrdenar,
    required this.onSeleccionar,
    required this.onComparar,
  });
  final EstadoPrecios estado;
  final List<EstadisticaProducto> estadisticas;
  final EstadisticaProducto seleccionada;
  final Set<String> comparar;
  final Filtros filtros;
  final OrdenTabla orden;
  final bool ascendente;
  final ValueChanged<OrdenTabla> onOrdenar;
  final ValueChanged<EstadisticaProducto> onSeleccionar;
  final ValueChanged<EstadisticaProducto> onComparar;

  @override
  Widget build(BuildContext context) {
    final ahora = estado.ahora();
    return Panel(
      titulo: 'Tabla de precios',
      subtitulo: 'Toque una fila para ver sus gráficas. Marque la casilla para comparar hasta tres productos.',
      hijo: _Desplazable(
        child: DataTable(
          showCheckboxColumn: false, // la casilla de "seleccionar" de Material no hace nada aquí
          dataRowMinHeight: 54,
          dataRowMaxHeight: 66,
          headingTextStyle: const TextStyle(fontWeight: FontWeight.w800, color: Colores.texto),
          // Las columnas con flecha ordenan la tabla; tocarlas otra vez invierte el sentido.
          sortColumnIndex: switch (orden) {
            OrdenTabla.nombre => 1,
            OrdenTabla.reportes => 3,
            OrdenTabla.precio => 6,
            OrdenTabla.variacion => 7,
            OrdenTabla.reciente => 9,
          },
          sortAscending: ascendente,
          columns: [
            const DataColumn(label: Text('Comparar')),
            DataColumn(label: const Text('Producto'), onSort: (_, _) => onOrdenar(OrdenTabla.nombre)),
            const DataColumn(label: Text('Unidad')),
            DataColumn(
                label: const Text('Reportes'), numeric: true, onSort: (_, _) => onOrdenar(OrdenTabla.reportes)),
            const DataColumn(label: Text('Más bajo'), numeric: true),
            const DataColumn(label: Text('Más alto'), numeric: true),
            DataColumn(
                label: const Text('Precio típico'), numeric: true, onSort: (_, _) => onOrdenar(OrdenTabla.precio)),
            DataColumn(label: const Text('Semana'), onSort: (_, _) => onOrdenar(OrdenTabla.variacion)),
            const DataColumn(label: Text('Últimos días')),
            DataColumn(
                label: const Text('Último'), numeric: true, onSort: (_, _) => onOrdenar(OrdenTabla.reciente)),
          ],
          rows: [
            for (final e in estadisticas)
              DataRow(
                selected: e.producto.id == seleccionada.producto.id && e.unidad.id == seleccionada.unidad.id,
                onSelectChanged: (_) => onSeleccionar(e),
                cells: [
                  DataCell(Checkbox(
                    value: comparar.contains('${e.producto.id}-${e.unidad.id}'),
                    onChanged: (_) => onComparar(e),
                  )),
                  DataCell(Row(
                    children: [
                      IconoProducto(producto: e.producto, tamano: 20),
                      const SizedBox(width: 8),
                      Text(e.producto.nombre, style: const TextStyle(fontWeight: FontWeight.w700)),
                      if (e.atipicos.isNotEmpty) ...[const SizedBox(width: 6), const MarcaAtipico()],
                    ],
                  )),
                  DataCell(Text(e.unidad.singular)),
                  DataCell(Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('${e.reportes}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('${e.reportantes} ${e.reportantes == 1 ? 'persona' : 'personas'}',
                          style: const TextStyle(fontSize: 11, color: Colores.apagado)),
                    ],
                  )),
                  DataCell(_Celda(registro: e.masBarato, color: Colores.verdeOscuro)),
                  DataCell(_Celda(registro: e.masCaro, color: Colores.naranja)),
                  DataCell(Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(formatearPrecio(e.precioTipico), style: const TextStyle(fontWeight: FontWeight.w800)),
                      // Con pocos reportes se muestra la mediana, y se dice.
                      Text(e.pocosReportes ? 'mediana' : 'promedio',
                          style: const TextStyle(fontSize: 11, color: Colores.apagado)),
                    ],
                  )),
                  DataCell(VariacionSemanal(variacion: e.variacionSemanal)),
                  DataCell(MiniGrafica(
                    valores: estado
                        .serieDiaria(e.producto, e.unidad, filtros: filtros)
                        .map((p) => p.promedio)
                        .toList(),
                  )),
                  DataCell(Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(e.ultimo.tendencia.icon, size: 16, color: colorTendencia(e.ultimo.tendencia)),
                          const SizedBox(width: 4),
                          Text(formatearPrecio(e.ultimo.precio),
                              style: const TextStyle(fontWeight: FontWeight.w800)),
                        ],
                      ),
                      Frescura(fecha: e.ultimo.fecha, ahora: ahora),
                    ],
                  )),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Un precio con el día y el mercado en que se dio.
class _Celda extends StatelessWidget {
  const _Celda({required this.registro, required this.color});
  final RegistroPrecio registro;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(formatearPrecio(registro.precio), style: TextStyle(fontWeight: FontWeight.w800, color: color)),
        Text('${formatearDia(registro.fecha)} · ${registro.mercado.nombre}',
            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colores.apagado)),
      ],
    );
  }
}

/// Los precios según los van registrando: el tablero se actualiza solo cada 20 segundos.
class _EnTiempoReal extends StatelessWidget {
  const _EnTiempoReal({required this.estado, required this.filtros});
  final EstadoPrecios estado;
  final Filtros filtros;

  @override
  Widget build(BuildContext context) {
    final reportes = estado.ultimosReportes(filtros: filtros);
    final ahora = estado.ahora();
    // Contra todos los precios, no solo los de la lista: el que lo respalda puede ser más viejo.
    final confirmados = ConsultarEstadisticas.confirmados(estado.registros);

    return Panel(
      titulo: 'Lo que se está registrando',
      subtitulo: 'Los últimos precios que ha reportado la comunidad, del más reciente al más antiguo.',
      hijo: _Desplazable(
        child: DataTable(
          dataRowMinHeight: 44,
          dataRowMaxHeight: 52,
          headingTextStyle: const TextStyle(fontWeight: FontWeight.w800, color: Colores.texto),
          columns: const [
            DataColumn(label: Text('Cuándo')),
            DataColumn(label: Text('Producto')),
            DataColumn(label: Text('Mercado')),
            DataColumn(label: Text('Unidad')),
            DataColumn(label: Text('Precio'), numeric: true),
            DataColumn(label: Text('Reportó')),
          ],
          rows: [
            for (final (i, reporte) in reportes.indexed)
              DataRow(
                // El más reciente va resaltado: es el que acaba de entrar.
                color: i == 0 ? WidgetStatePropertyAll(Colores.verdeSuave.withValues(alpha: 0.6)) : null,
                cells: [
                  DataCell(Text(formatearCuando(reporte.fecha, ahora),
                      style: const TextStyle(fontSize: 13, color: Colores.apagado))),
                  DataCell(Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconoProducto(producto: reporte.producto, tamano: 18),
                      const SizedBox(width: 8),
                      Text(reporte.producto.nombre, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  )),
                  DataCell(Text(reporte.mercado.nombre)),
                  DataCell(Text(reporte.unidad.singular)),
                  DataCell(Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(reporte.tendencia.icon, size: 16, color: colorTendencia(reporte.tendencia)),
                      const SizedBox(width: 6),
                      Text(formatearPrecio(reporte.precio), style: const TextStyle(fontWeight: FontWeight.w800)),
                      if (confirmados.contains(reporte.id)) ...[const SizedBox(width: 6), const MarcaConfirmado()],
                    ],
                  )),
                  DataCell(Text(reporte.reportadoPor)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Contenido más ancho que la pantalla, con una barra de desplazamiento siempre visible: sin ella
/// no se ve que la tabla sigue hacia la derecha.
class _Desplazable extends StatefulWidget {
  const _Desplazable({required this.child});
  final Widget child;

  @override
  State<_Desplazable> createState() => _DesplazableState();
}

class _DesplazableState extends State<_Desplazable> {
  final _barra = ScrollController();

  @override
  void dispose() {
    _barra.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      controller: _barra,
      thumbVisibility: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: SingleChildScrollView(
          controller: _barra,
          scrollDirection: Axis.horizontal,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Tarjeta con título, subtítulo y contenido. Es pública para que las pruebas puedan medir su
/// ancho y comprobar que en un celular ocupa la pantalla completa.
class Panel extends StatefulWidget {
  const Panel(
      {super.key, required this.titulo, required this.subtitulo, required this.hijo, this.expandido = false});
  final String titulo;
  final String subtitulo;
  final Widget hijo;

  /// true cuando el panel va dentro de una fila de alto fijo y el contenido debe llenarla.
  final bool expandido;

  @override
  State<Panel> createState() => _PanelState();
}

class _PanelState extends State<Panel> {
  bool _encima = false;

  @override
  Widget build(BuildContext context) {
    // Al pasar el cursor el panel se levanta un poco: se entiende que es una tarjeta, no un recuadro
    // pintado, y ayuda a saber en cuál se está trabajando.
    return MouseRegion(
      onEnter: (_) => setState(() => _encima = true),
      onExit: (_) => setState(() => _encima = false),
      child: AnimatedSlide(
        offset: _encima ? const Offset(0, -0.006) : Offset.zero,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: decoracionTarjeta(elevacion: _encima ? 1 : 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text(widget.subtitulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colores.apagado, fontSize: 13)),
              const SizedBox(height: 18),
              if (widget.expandido) Expanded(child: widget.hijo) else widget.hijo,
            ],
          ),
        ),
      ),
    );
  }
}

/// Aparición suave de cada panel la primera vez que se dibuja: sube y se funde.
class _Aparece extends StatelessWidget {
  const _Aparece({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      builder: (context, avance, hijo) => Opacity(
        opacity: avance,
        child: Transform.translate(offset: Offset(0, 16 * (1 - avance)), child: hijo),
      ),
      child: child,
    );
  }
}

/// Número que cuenta hasta su valor en vez de aparecer de golpe.
class _NumeroAnimado extends StatelessWidget {
  const _NumeroAnimado({required this.valor, required this.formato, required this.estilo});
  final num valor;
  final String Function(num) formato;
  final TextStyle estilo;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: valor.toDouble()),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, actual, _) => Text(formato(actual), style: estilo),
    );
  }
}
