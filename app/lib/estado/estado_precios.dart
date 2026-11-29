import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/gateways/almacen_local.dart';
import '../domain/gateways/repositorio_monitoreo.dart';
import '../domain/model/catalogo.dart';
import '../domain/model/cuenta_resumen.dart';
import '../domain/model/error_app.dart';
import '../domain/model/estadistica_producto.dart';
import '../domain/model/evento_uso.dart';
import '../domain/model/filtros.dart';
import '../domain/model/precio_pendiente.dart';
import '../domain/model/producto.dart';
import '../domain/model/rango_fechas.dart';
import '../domain/model/registro_precio.dart';
import '../domain/model/sesion.dart';
import '../domain/model/usuario.dart';
import '../domain/usecase/administrar_cuentas.dart';
import '../domain/usecase/borrar_precio.dart';
import '../domain/usecase/consultar_alertas.dart';
import '../domain/usecase/consultar_catalogo.dart';
import '../domain/usecase/consultar_estadisticas.dart';
import '../domain/usecase/consultar_precios.dart';
import '../domain/usecase/corregir_precio.dart';
import '../domain/usecase/crear_cuenta.dart';
import '../domain/usecase/crear_producto.dart';
import '../domain/usecase/iniciar_sesion.dart';
import '../domain/usecase/precios_sin_senal.dart';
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
    this.administrarCuentas,
    this.sinSenal,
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

  /// Lo que solo puede hacer el equipo del proyecto. Nulo en las pruebas.
  final AdministrarCuentas? administrarCuentas;

  /// Dónde esperan los precios guardados sin señal (HU-12). Nulo si no hay almacenamiento: entonces
  /// sin señal se muestra el error, como antes.
  final PreciosSinSenal? sinSenal;

  /// Qué va anotando la aplicación sobre su propio uso. Las pantallas llaman a `uso.anotar(...)`.
  final RegistrarUso uso;

  /// Manda lo acumulado. Va con el token cuando hay sesión, para que el servidor sepa que el
  /// evento fue de alguien con cuenta; sin sesión queda anónimo.
  Future<void> enviarUso() => uso.enviar(token: _sesion?.token);

  // --- Administración (solo para el equipo del proyecto) ----------------------------------

  /// Las cuentas que existen, o null si todavía no se han pedido.
  List<CuentaResumen>? cuentas;

  /// Si esta cuenta puede administrar. Sale de preguntarle al servidor, no de creerle al
  /// cliente: esconder la sección es comodidad, y quien manda es el 403 de la API.
  bool esAdmin = false;

  String? errorCuentas;

  /// Pide la lista de cuentas. Una cuenta normal recibe un 403, y eso no es un error que haya
  /// que mostrarle: simplemente no tiene panel.
  Future<void> cargarCuentas() async {
    final sesion = _sesion;
    final admin = administrarCuentas;
    if (sesion == null || admin == null) {
      esAdmin = false;
      cuentas = null;
      notifyListeners();
      return;
    }
    errorCuentas = null;
    try {
      cuentas = await admin.listar(sesion);
      esAdmin = true;
    } on SinPermisoException {
      esAdmin = false;
      cuentas = null;
    } on SesionVencidaException {
      cerrarSesion();
      return;
    } on ErrorApp catch (e) {
      errorCuentas = e.message;
    }
    notifyListeners();
  }

  /// Crea la cuenta de un productor. Devuelve el mensaje de error, o null si quedó.
  Future<String?> crearCuentaDeProductor({
    required String nombre,
    required String telefono,
    required String clave,
    required bool autorizacionFirmada,
  }) async {
    final sesion = _sesion;
    final admin = administrarCuentas;
    if (sesion == null || admin == null) return 'Inicie sesión de nuevo.';
    try {
      await admin.crear(
        sesion: sesion,
        nombre: nombre,
        telefono: telefono,
        clave: clave,
        autorizacionFirmada: autorizacionFirmada,
      );
      await cargarCuentas();
      return null;
    } on ErrorApp catch (e) {
      return e.message;
    }
  }

  /// Le pone contraseña nueva a quien olvidó la suya.
  Future<String?> restablecerClave({required CuentaResumen cuenta, required String clave}) async {
    final sesion = _sesion;
    final admin = administrarCuentas;
    if (sesion == null || admin == null) return 'Inicie sesión de nuevo.';
    try {
      await admin.restablecerClave(sesion: sesion, cuenta: cuenta, clave: clave);
      return null;
    } on ErrorApp catch (e) {
      return e.message;
    }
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
    // Si los precios llegaron es que hay señal: buen momento para mandar lo que esperaba.
    if (errorCarga == null) await enviarPendientes();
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
    cuentas = null;
    unawaited(_sesionLocal.borrar());
    notifyListeners();
  }

  /// Si [tendencia] es null, el servidor la calcula contra el último precio.
  ///
  /// Devuelve null cuando no hubo señal (HU-12): el precio quedó guardado en el celular y sale solo
  /// cuando vuelva la conexión, con [enviarPendientes].
  Future<RegistroPrecio?> guardarPrecio({
    required Producto producto,
    required Mercado mercado,
    required Unidad unidad,
    required int precio,
    Tendencia? tendencia,
  }) async {
    final cola = sinSenal;
    // La clave va desde el primer intento: si este llega al servidor y la respuesta se pierde, el
    // reenvío desde la cola lleva la misma y el precio no queda dos veces.
    final clave = cola?.nuevaClave();
    final guardadoEn = ahora();
    try {
      final registro = await registrarPrecio.ejecutar(
        sesion: _sesion,
        catalogo: catalogo,
        producto: producto,
        mercado: mercado,
        unidad: unidad,
        precio: precio,
        tendencia: tendencia,
        claveEnvio: clave,
      );
      _registros.insert(0, registro);
      uso.anotar(TipoEvento.registrarPrecio, productoId: producto.id, mercadoId: mercado.id);
      notifyListeners();
      return registro;
    } on SesionVencidaException {
      cerrarSesion();
      rethrow;
    } on SinConexionException {
      final sesion = _sesion;
      if (cola == null || clave == null || sesion == null) rethrow;
      await cola.guardar(PrecioPendiente(
        clave: clave,
        usuarioId: sesion.usuario.id,
        productoId: producto.id,
        mercadoId: mercado.id,
        unidadId: unidad.id,
        precio: precio,
        tendencia: tendencia,
        guardadoEn: guardadoEn,
      ));
      uso.anotar(TipoEvento.registrarPrecio, productoId: producto.id, mercadoId: mercado.id, detalle: 'sin señal');
      notifyListeners();
      return null;
    }
  }

  /// Los precios de quien tiene la sesión que esperan señal para salir (HU-12).
  List<PrecioPendiente> get preciosPendientes {
    final yo = usuarioActual;
    if (yo == null) return const [];
    return sinSenal?.pendientes.where((p) => p.usuarioId == yo.id).toList() ?? const [];
  }

  /// Lo que el servidor no aceptó de lo que esperaba señal, para contárselo al productor.
  String? avisoSinSenal;

  /// HU-12: manda los precios que quedaron guardados sin señal.
  ///
  /// Se llama al abrir la aplicación, al entrar, cada rato mientras está abierta y al volver a ella.
  /// Si sigue sin señal no pasa nada: lo pendiente se queda para la siguiente vez.
  Future<void> enviarPendientes() async {
    final cola = sinSenal;
    final sesion = _sesion;
    if (cola == null || sesion == null || catalogo.productos.isEmpty || preciosPendientes.isEmpty) return;
    try {
      final r = await cola.enviar(sesion: sesion, catalogo: catalogo);
      for (final registro in r.enviados) {
        if (_registros.any((x) => x.id == registro.id)) continue;
        // Llega con la hora en que se guardó, que puede ser de hace rato: va en su puesto, no de primero.
        final donde = _registros.indexWhere((x) => x.fecha.isBefore(registro.fecha));
        _registros.insert(donde < 0 ? _registros.length : donde, registro);
      }
      if (r.rechazados.isNotEmpty) avisoSinSenal = 'No se pudo enviar ${r.rechazados.join('; ')}.';
      notifyListeners();
    } on SesionVencidaException {
      cerrarSesion();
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
      // Al entrar se averigua si esta cuenta administra, y salen los precios que esperaban señal.
      unawaited(cargarCuentas());
      unawaited(enviarPendientes());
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
