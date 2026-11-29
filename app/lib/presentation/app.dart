import 'dart:async';

import 'package:flutter/material.dart';
import 'package:surco/domain/model/evento_uso.dart';
import 'package:surco/domain/model/producto.dart';
import 'package:surco/domain/usecase/pedir_calificacion.dart';
import 'package:surco/estado/estado_precios.dart';
import 'package:surco/estado/preferencias.dart';
import 'package:surco/ui/fondo.dart';
import 'package:surco/ui/imagen_nitida.dart';
import 'package:surco/ui/tema.dart';
import 'package:surco/ui/widgets/dialogo_calificacion.dart';

import 'screens/pantalla_ayuda.dart';
import 'screens/pantalla_detalle_producto.dart';
import 'screens/pantalla_inicio.dart';
import 'screens/pantalla_inicio_sesion.dart';
import 'screens/pantalla_mis_precios.dart';
import 'screens/pantalla_precios.dart';
import 'screens/pantalla_registro.dart';
import 'seccion.dart';

class SurcoApp extends StatefulWidget {
  const SurcoApp({super.key, required this.estado, this.preferencias});
  final EstadoPrecios estado;

  /// Los ajustes guardados en el celular. En las pruebas se omite y no se guarda nada.
  final Preferencias? preferencias;

  @override
  State<SurcoApp> createState() => _SurcoAppState();
}

class _SurcoAppState extends State<SurcoApp> {
  late final Preferencias _preferencias = widget.preferencias ?? Preferencias();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _preferencias,
      builder: (context, _) {
        // La paleta de tema.dart se ajusta antes de construir el tema y las tarjetas.
        altoContraste = _preferencias.altoContraste;
        return MaterialApp(
          title: 'Surco',
          debugShowCheckedModeBanner: false,
          theme: construirTema(),
          builder: (context, child) {
            final medios = MediaQuery.of(context);
            // Se multiplica sobre la escala que el celular ya tenga puesta, no se reemplaza: quien
            // ya tiene la letra grande en el sistema no la ve achicarse al prender el ajuste.
            final escalaDelSistema = medios.textScaler.scale(14) / 14;
            return MediaQuery(
              data: medios.copyWith(
                textScaler: TextScaler.linear(escalaDelSistema * (_preferencias.letraGrande ? 1.35 : 1)),
              ),
              child: child!,
            );
          },
          home: MarcoApp(estado: widget.estado, preferencias: _preferencias),
        );
      },
    );
  }
}

class MarcoApp extends StatefulWidget {
  const MarcoApp({super.key, required this.estado, required this.preferencias});
  final EstadoPrecios estado;
  final Preferencias preferencias;

  @override
  State<MarcoApp> createState() => _AppShellState();
}

class _AppShellState extends State<MarcoApp> with WidgetsBindingObserver {
  Seccion _tab = Seccion.inicio;
  Producto? _detalle;

  /// Cada cuánto se manda lo que el monitoreo lleva acumulado.
  static const _cadaCuantoSeManda = Duration(seconds: 45);

  /// Cuánto se espera antes de preguntar por una calificación. Lo justo para que la persona
  /// alcance a ver los precios: una ventana encima de una pantalla todavía vacía se cierra sin
  /// leerla.
  static const _esperaAntesDePreguntar = Duration(seconds: 8);

  Timer? _envioDeUso;

  /// "Mis reportes" solo tiene sentido con sesión abierta: sin ella no se muestra la pestaña.
  List<Seccion> get _pestanas => [
        for (final tab in Seccion.values)
          if (tab != Seccion.misReportes || widget.estado.usuarioActual != null) tab,
      ];

  @override
  void initState() {
    super.initState();
    widget.estado.actualizar();
    WidgetsBinding.instance.addObserver(this);
    widget.estado.uso.anotar(TipoEvento.abrirApp);
    unawaited(widget.preferencias.contarApertura());
    _envioDeUso = Timer.periodic(_cadaCuantoSeManda, (_) {
      unawaited(widget.estado.enviarUso());
      // HU-12: los precios guardados sin señal salen en cuanto la haya, sin que nadie toque nada.
      unawaited(widget.estado.enviarPendientes());
    });
    unawaited(_quizasPreguntar());
    // Con una sesión que quedó de la última vez, aquí se averigua si administra.
    unawaited(widget.estado.cargarCuentas());
  }

  @override
  void dispose() {
    _envioDeUso?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(widget.estado.enviarUso());
    super.dispose();
  }

  /// Al salirse de la aplicación se manda lo que quedó pendiente: si se espera al siguiente
  /// arranque, lo de la sesión de hoy puede no llegar nunca.
  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.paused || estado == AppLifecycleState.detached) {
      unawaited(widget.estado.enviarUso());
    }
    if (estado == AppLifecycleState.resumed) unawaited(widget.estado.enviarPendientes());
  }

  /// Pregunta qué le pareció una funcionalidad, si toca.
  ///
  /// Quién decide si toca y cuál preguntar es [PedirCalificacion], que no sabe de pantallas y se
  /// puede probar sin Flutter.
  Future<void> _quizasPreguntar() async {
    final preferencias = widget.preferencias;
    final ahora = widget.estado.ahora();
    final cual = PedirCalificacion.queCalificar(
      aperturas: preferencias.aperturas,
      ultimaPregunta: preferencias.ultimaCalificacion,
      ahora: ahora,
      haySesion: widget.estado.usuarioActual != null,
      semilla: ahora.millisecondsSinceEpoch,
    );
    if (cual == null) return;
    // Se anota antes de preguntar: quien cierra la ventana sin calificar tampoco quiere verla
    // otra vez mañana.
    await preferencias.anotarCalificacionPedida(ahora);
    await Future<void>.delayed(_esperaAntesDePreguntar);
    if (!mounted) return;
    final respuesta = await preguntarCalificacion(context, texto: cual.texto);
    if (respuesta == null) return;
    final llego = await widget.estado.calificar(
      funcionalidad: cual.clave,
      estrellas: respuesta.estrellas,
      comentario: respuesta.comentario,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(llego
          ? '¡Gracias! Su opinión nos ayuda a mejorar la aplicación.'
          : 'No pudimos enviar su opinión. Revise su internet.'),
    ));
  }

  void _irA(Seccion tab) {
    setState(() {
      _tab = tab;
      _detalle = null;
    });
    if (tab == Seccion.ayuda) widget.estado.uso.anotar(TipoEvento.abrirAyuda);
    // Al volver a consultar se ven los precios que registraron otras personas.
    if (tab == Seccion.inicio || tab == Seccion.precios) widget.estado.actualizar();
  }

  Future<void> _actualizar() async {
    await widget.estado.actualizar();
    final error = widget.estado.errorCarga;
    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  /// Carga inicial, error sin datos, o la pantalla con "deslizar hacia abajo para actualizar".
  Widget _conDatos(Widget screen) {
    final estado = widget.estado;
    if (estado.registros.isEmpty && estado.cargando) return const Center(child: CircularProgressIndicator());
    if (estado.registros.isEmpty && estado.errorCarga != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded, size: 48, color: Colores.apagado),
              const SizedBox(height: 12),
              Text(estado.errorCarga!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 16),
              FilledButton(onPressed: estado.actualizar, child: const Text('Reintentar')),
            ],
          ),
        ),
      );
    }
    return RefreshIndicator(color: Colores.verde, onRefresh: _actualizar, child: screen);
  }

  void _verProducto(Producto producto) {
    widget.estado.uso.anotar(TipoEvento.verProducto, productoId: producto.id);
    setState(() => _detalle = producto);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const _Encabezado(),
          Expanded(
            // El mismo fondo del tablero: figuras muy tenues en los colores del proyecto. En alto
            // contraste se quitan, porque cualquier adorno detrás del texto le resta legibilidad.
            child: _ConFondo(
              conFiguras: !widget.preferencias.altoContraste,
              child: ListenableBuilder(listenable: widget.estado, builder: (context, _) => _cuerpo()),
            ),
          ),
        ],
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: widget.estado,
        builder: (context, _) {
          final pestanas = _pestanas;
          return NavigationBar(
            selectedIndex: pestanas.indexOf(_tab).clamp(0, pestanas.length - 1),
            onDestinationSelected: (i) => _irA(pestanas[i]),
            destinations: [
              for (final tab in pestanas) NavigationDestination(icon: Icon(tab.icon), label: tab.label),
            ],
          );
        },
      ),
    );
  }

  Widget _cuerpo() {
    final estado = widget.estado;
    final detalle = _detalle;
    if (detalle != null) {
      return _conDatos(
          PantallaDetalleProducto(estado: estado, producto: detalle, alVolver: () => setState(() => _detalle = null)));
    }
    return switch (_tab) {
      Seccion.inicio => _conDatos(PantallaInicio(
          estado: estado,
          preferencias: widget.preferencias,
          onVerPrecios: () => _irA(Seccion.precios),
          onRegistrar: () => _irA(Seccion.registrar),
          onProducto: _verProducto,
        )),
      Seccion.precios => _conDatos(PantallaPrecios(
          estado: estado,
          preferencias: widget.preferencias,
          onProducto: _verProducto,
        )),
      Seccion.registrar => estado.usuarioActual == null
          ? PantallaInicioSesion(estado: estado)
          : PantallaRegistro(estado: estado, onInicio: () => _irA(Seccion.inicio)),
      // La pestaña solo aparece con sesión; si la sesión se vence mientras está abierta, se
      // vuelve a pedir entrar en vez de mostrar una lista vacía.
      Seccion.misReportes => estado.usuarioActual == null
          ? PantallaInicioSesion(estado: estado)
          : _conDatos(PantallaMisPrecios(estado: estado)),
      Seccion.ayuda => PantallaAyuda(estado: estado, preferencias: widget.preferencias),
    };
  }
}

class _ConFondo extends StatelessWidget {
  const _ConFondo({required this.conFiguras, required this.child});
  final bool conFiguras;
  final Widget child;

  @override
  Widget build(BuildContext context) => conFiguras ? FondoDeMarca(child: child) : child;
}

class _Encabezado extends StatelessWidget {
  const _Encabezado();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        // Degradado en los verdes de la marca y sombra abajo: la barra deja de ser un bloque plano
        // y el contenido se siente por debajo de ella.
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colores.verdeOscuro, Colores.verde],
        ),
        boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 3))],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3))],
                ),
                child: ImagenNitida('assets/images/icono.png', lado: 40),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Surco',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.2)),
                    Text('Precios del campo, para el campo',
                        style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
