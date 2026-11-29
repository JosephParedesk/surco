import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/gateways/almacen_local.dart';
import '../domain/gateways/repositorio_monitoreo.dart';
import '../domain/model/catalogo.dart';
import '../domain/model/error_app.dart';
import '../domain/model/estadistica_producto.dart';
import '../domain/model/evento_uso.dart';
import '../domain/model/filtros.dart';
import '../domain/model/metricas.dart';
import '../domain/model/producto.dart';
import '../domain/model/rango_fechas.dart';
import '../domain/model/registro_precio.dart';
import '../domain/model/sesion.dart';
import '../domain/model/usuario.dart';
import '../domain/usecase/borrar_precio.dart';
import '../domain/usecase/consultar_alertas.dart';
import '../domain/usecase/consultar_catalogo.dart';
import '../domain/usecase/consultar_estadisticas.dart';
import '../domain/usecase/consultar_metricas.dart';
import '../domain/usecase/consultar_precios.dart';
import '../domain/usecase/corregir_precio.dart';
import '../domain/usecase/crear_cuenta.dart';
import '../domain/usecase/crear_producto.dart';
import '../domain/usecase/iniciar_sesion.dart';
import '../domain/usecase/registrar_precio.dart';
import '../domain/usecase/registrar_uso.dart';
import 'sesion_local.dart';

/// Estado que ven las pantallas: catálogo, sesión, precios, carga y errores.
/// Solo llama a casos de uso.
class EstadoPrecios extends ChangeNotifier {
  EstadoPrecios({
    required this.consultarCatalogo,
    required this.consultarPrecios,
    required this.registrarPrecio,
    required this.corregirPrecio,
    required this.borrarPrecio,
    required this.crearProducto,
    required this.iniciarSesion,
    required this.crearCuenta,
    this.consultarMetricas,
    AlmacenLocal? almacen,
    DateTime Function()? reloj,
    RegistrarUso? uso,
  })  : ahora = reloj ?? DateTime.now,
        uso = uso ?? RegistrarUso(const _MonitoreoApagado(), dispositivo: 'sin-monitoreo'),
        _sesionLocal = SesionLocal(almacen) {
    // La sesión que quedó de la última vez: el productor sigue dentro sin volver a escribir nada.
    _sesion = _sesionLocal.leer(ahora: ahora());
  }

  final ConsultarCatalogo consultarCatalogo;
  final ConsultarPrecios consultarPrecios;
  final RegistrarPrecio registrarPrecio;
  final CorregirPrecio corregirPrecio;
  final BorrarPrecio borrarPrecio;
  final CrearProducto crearProducto;
  final IniciarSesion iniciarSesion;
  final CrearCuenta crearCuenta;
  final DateTime Function() ahora;

  /// Solo en el tablero: el resumen de uso del panel de monitoreo. La aplicación del celular no
  /// lo trae, porque el panel es una pantalla de computador.
  final ConsultarMetricas? consultarMetricas;

  /// Qué va anotando la aplicación sobre su propio uso. Las pantallas llaman a `uso.anotar(...)`.
  final RegistrarUso uso;

  /// Manda lo acumulado. Va con el token cuando hay sesión, para que el servidor sepa que el
  /// evento fue de alguien con cuenta; sin sesión queda anónimo.
  Future<void> enviarUso() => uso.enviar(token: _sesion?.token);

  // --- Panel de monitoreo (HU de administración) -----------------------------------------

  /// El resumen de uso, o null si todavía no se ha cargado o la cuenta no es administradora.
  Metricas? metricas;

  /// Si la cuenta puede ver el panel. Sale de preguntarle al servidor, no de creerle al cliente:
  /// esconder la pestaña es una comodidad, y quien manda es el 403 de la API.
  bool esAdmin = false;

  String? errorMetricas;

  /// Cuántos días mira el panel. Se recuerda entre consultas para no volver al mes cada vez.
  int diasMetricas = 30;

  /// Trae el resumen del periodo.
  ///
  /// Una cuenta normal recibe un 403 y eso no es un error que haya que mostrarle: simplemente no
  /// tiene panel, y la pestaña no aparece.
  Future<void> cargarMetricas({int? dias}) async {
    final sesion = _sesion;
    final consultar = consultarMetricas;
    if (sesion == null || consultar == null) {
      esAdmin = false;
      metricas = null;
      notifyListeners();
      return;
    }
    diasMetricas = dias ?? diasMetricas;
    errorMetricas = null;
    if (dias != null) metricas = null;
    notifyListeners();
    try {
      metricas = await consultar.ejecutar(sesion: sesion, dias: diasMetricas);
      esAdmin = true;
    } on SinPermisoException {
      esAdmin = false;
      metricas = null;
    } on SesionVencidaException {
      cerrarSesion();
      return;
    } on ErrorApp catch (e) {
      errorMetricas = e.message;
    }
    notifyListeners();
  }

  /// Manda la nota que la persona le puso a una funcionalidad. Devuelve si alcanzó a llegar.
  Future<bool> calificar({
    required String funcionalidad,
    required int estrellas,
    String? comentario,
  }) =>
      uso.calificar(
        funcionalidad: funcionalidad,
        estrellas: estrellas,
        comentario: comentario,
        token: _sesion?.token,
      );

  /// Dónde se guarda la sesión entre una apertura y otra.
  final SesionLocal _sesionLocal;

  List<RegistroPrecio> _registros = [];
  Sesion? _sesion;
  Catalogo catalogo = Catalogo.vacio;
  bool cargando = false;
  String? errorCarga;

  Usuario? get usuarioActual => _sesion?.usuario;

  /// Más recientes primero.
  List<RegistroPrecio> get registros => List.unmodifiable(_registros);

  List<RegistroPrecio> historialDe(Producto producto) => ConsultarPrecios.historialDe(_registros, producto);

  List<RegistroPrecio> ultimoPorProducto() => ConsultarPrecios.ultimoPorProducto(_registros);

  /// Los precios que quedan después de aplicar los filtros del tablero (HU-10).
  List<RegistroPrecio> registrosFiltrados(Filtros filtros) => filtros.aplicar(_registros, ahora: ahora());

  /// Estadística del tablero web: un resumen por producto y unidad (HU-10).
  List<EstadisticaProducto> estadisticas({Filtros filtros = const Filtros(), OrdenTabla? orden,
      bool ascendente = false}) {
    final filas = ConsultarEstadisticas.porProducto(registrosFiltrados(filtros), hasta: ahora());
    return orden == null ? filas : ConsultarEstadisticas.ordenar(filas, orden, ascendente: ascendente);
  }

  /// El producto cuyo precio más cambia entre mercados y días (HU-10).
  EstadisticaProducto? masVariable({Filtros filtros = const Filtros()}) =>
      ConsultarEstadisticas.masVariable(registrosFiltrados(filtros));

  /// Precio típico por mercado de un producto, para comparar dónde se paga mejor (HU-10).
  ///
  /// El filtro de mercado no se aplica aquí: este panel compara justamente entre mercados.
  Map<Mercado, int> precioTipicoPorMercado(Producto producto, Unidad unidad,
          {Filtros filtros = const Filtros()}) =>
      ConsultarEstadisticas.precioTipicoPorMercado(
          registrosFiltrados(filtros.copiarCon(limpiarMercado: true)), producto, unidad);

  /// Mapa de calor: precio de cada producto en cada mercado (HU-10).
  Map<EstadisticaProducto, Map<Mercado, int>> porProductoYMercado({Filtros filtros = const Filtros()}) =>
      ConsultarEstadisticas.porProductoYMercado(
          registrosFiltrados(filtros.copiarCon(limpiarMercado: true)), hasta: ahora());

  /// Cuántos precios se han reportado en cada categoría (HU-10).
  ///
  /// El filtro de categoría no se aplica aquí: este panel compara justamente entre categorías.
  Map<Categoria, int> reportesPorCategoria({Filtros filtros = const Filtros()}) =>
      ConsultarEstadisticas.reportesPorCategoria(
          registrosFiltrados(filtros.copiarCon(limpiarCategoria: true)));

  /// Actividad de la comunidad: precios reportados por día (HU-10).
  List<({DateTime dia, int reportes})> reportesPorDia({int dias = 14, Filtros filtros = const Filtros()}) =>
      ConsultarEstadisticas.reportesPorDia(
          // El periodo no recorta esta gráfica: siempre muestra los últimos catorce días.
          filtros.copiarCon(rango: RangoFechas.todo).aplicar(_registros, ahora: ahora()),
          hasta: ahora(),
          dias: dias);

  /// Cómo ha cambiado el precio de un producto día a día (HU-10).
  List<({DateTime dia, int promedio})> serieDiaria(Producto producto, Unidad unidad,
          {Filtros filtros = const Filtros()}) =>
      ConsultarEstadisticas.serieDiaria(registrosFiltrados(filtros), producto, unidad);

  /// Cuánto cambió el precio de un producto frente a la semana pasada (HU-10).
  double? variacionSemanal(Producto producto, Unidad unidad) => ConsultarEstadisticas.variacionSemanal(
      _registros.where((r) => r.producto.id == producto.id && r.unidad.id == unidad.id).toList(),
      hasta: ahora());

  /// Cambios de precio en los productos que el productor sigue (HU-13).
  ///
  /// Qué sigue y qué ya vio son preferencias del celular, no del negocio: por eso entran como
  /// parámetros en vez de que el estado conozca las preferencias.
  List<Alerta> alertas({required Set<int> seguidos, required Map<int, int> preciosVistos}) =>
      ConsultarAlertas.deSeguidos(_registros, seguidos: seguidos, preciosVistos: preciosVistos);

  /// Los últimos precios que ha reportado la comunidad, del más reciente al más antiguo (HU-10).
  List<RegistroPrecio> ultimosReportes({int cuantos = 12, Filtros filtros = const Filtros()}) =>
      registrosFiltrados(filtros).take(cuantos).toList();

  /// Los precios que reportó el productor con sesión, más recientes primero (HU-15).
  ///
  /// Salen de los mismos precios que ya se consultaron, así que son los suyos dentro de los
  /// últimos que devuelve la API. Sin sesión no hay nada que mostrar.
  List<RegistroPrecio> misRegistros() {
    final yo = usuarioActual;
    if (yo == null) return const [];
    return _registros.where((r) => r.esDe(yo.id)).toList();
  }

  /// Corrige un precio propio y lo reemplaza en la lista que ven las pantallas (HU-15).
  Future<RegistroPrecio> corregirMiPrecio({
    required RegistroPrecio registro,
    required int precio,
    Tendencia? tendencia,
  }) async {
    try {
      final corregido = await corregirPrecio.ejecutar(
        sesion: _sesion,
        catalogo: catalogo,
        registro: registro,
        precio: precio,
        tendencia: tendencia,
      );
      final donde = _registros.indexWhere((r) => r.id == registro.id);
      if (donde >= 0) _registros[donde] = corregido;
      uso.anotar(TipoEvento.corregirPrecio, productoId: registro.producto.id);
      notifyListeners();
      return corregido;
    } on SesionVencidaException {
      cerrarSesion();
      rethrow;
    }
  }

  /// Borra un precio propio y lo quita de la lista que ven las pantallas (HU-15).
  Future<void> borrarMiPrecio(RegistroPrecio registro) async {
    try {
      await borrarPrecio.ejecutar(sesion: _sesion, registro: registro);
      _registros.removeWhere((r) => r.id == registro.id);
      uso.anotar(TipoEvento.borrarPrecio, productoId: registro.producto.id);
      notifyListeners();
    } on SesionVencidaException {
      cerrarSesion();
      rethrow;
    }
  }

  Future<void> actualizar() async {
    cargando = true;
    errorCarga = null;
    notifyListeners();
    try {
      catalogo = await consultarCatalogo.ejecutar();
      _registros = await consultarPrecios.ejecutar(catalogo);
    } on ErrorApp catch (e) {
      errorCarga = e.message;
    } finally {
      cargando = false;
      notifyListeners();
    }
  }

  /// Devuelve el mensaje de error, o null si inició sesión.
  Future<String?> entrar(String telefono, String clave) =>
      _abrirSesion(() => iniciarSesion.ejecutar(telefono, clave), TipoEvento.iniciarSesion);

  /// Devuelve el mensaje de error, o null si creó la cuenta (y queda con sesión iniciada).
  Future<String?> registrarCuenta(String nombre, String telefono, String clave,
          {required bool autorizaDatos}) =>
      _abrirSesion(() => crearCuenta.ejecutar(nombre, telefono, clave, autorizaDatos: autorizaDatos),
          TipoEvento.crearCuenta);

  void cerrarSesion() {
    _sesion = null;
    esAdmin = false;
    metricas = null;
    unawaited(_sesionLocal.borrar());
    notifyListeners();
  }

  /// Si [tendencia] es null, el servidor la calcula contra el último precio.
  Future<RegistroPrecio> guardarPrecio({
    required Producto producto,
    required Mercado mercado,
    required Unidad unidad,
    required int precio,
    Tendencia? tendencia,
  }) async {
    try {
      final registro = await registrarPrecio.ejecutar(
        sesion: _sesion,
        catalogo: catalogo,
        producto: producto,
        mercado: mercado,
        unidad: unidad,
        precio: precio,
        tendencia: tendencia,
      );
      _registros.insert(0, registro);
      uso.anotar(TipoEvento.registrarPrecio, productoId: producto.id, mercadoId: mercado.id);
      notifyListeners();
      return registro;
    } on SesionVencidaException {
      cerrarSesion();
      rethrow;
    }
  }

  /// Emoji propuesto mientras el productor escribe el nombre de un producto nuevo (HU-14).
  String sugerirEmoji(String nombre, Categoria categoria) =>
      CrearProducto.sugerencia(nombre, catalogo, categoria);

  /// Agrega un producto al catálogo compartido y lo deja disponible en la app (HU-14).
  Future<Producto> agregarProducto({
    required String nombre,
    required Categoria categoria,
    required Unidad unidadPorDefecto,
    required String emoji,
  }) async {
    try {
      final producto = await crearProducto.ejecutar(
        catalogo: catalogo,
        sesion: _sesion,
        nombre: nombre,
        categoria: categoria,
        unidadPorDefecto: unidadPorDefecto,
        emoji: emoji,
      );
      if (catalogo.productoPorId(producto.id) == null) {
        catalogo = catalogo.con(producto);
      }
      uso.anotar(TipoEvento.crearProducto, productoId: producto.id, detalle: producto.nombre);
      notifyListeners();
      return producto;
    } on SesionVencidaException {
      cerrarSesion();
      rethrow;
    }
  }

  Future<String?> _abrirSesion(Future<Sesion> Function() abrir, TipoEvento tipo) async {
    try {
      final sesion = await abrir();
      _sesion = sesion;
      uso.anotar(tipo);
      notifyListeners();
      // Al entrar se averigua si esta cuenta tiene panel de monitoreo.
      unawaited(cargarMetricas());
      await _sesionLocal.guardar(sesion);
      return null;
    } on ErrorApp catch (e) {
      return e.message;
    }
  }
}

/// Monitoreo apagado.
///
/// Es lo que usan las pruebas y cualquier pantalla armada a mano: así las pantallas pueden llamar
/// a `estado.uso.anotar(...)` sin preguntar si el monitoreo existe, y nada sale a la red.
class _MonitoreoApagado implements RepositorioMonitoreo {
  const _MonitoreoApagado();

  @override
  Future<void> enviarEventos(List<EventoUso> eventos,
      {required String dispositivo, String? token}) async {}

  @override
  Future<void> calificar({
    required String dispositivo,
    required String funcionalidad,
    required int estrellas,
    String? comentario,
    String? token,
  }) async {}
}
