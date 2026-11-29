import 'package:flutter/foundation.dart';

import '../domain/gateways/almacen_local.dart';
import '../domain/gateways/avisos_de_precio.dart';

/// Los ajustes que el productor elige y la aplicación recuerda en el celular.
///
/// Son preferencias de presentación: no son reglas de negocio ni viajan al servidor, así que viven
/// aquí y no en el dominio. Se guardan en [AlmacenLocal] para que sigan puestos la próxima vez.
class Preferencias extends ChangeNotifier {
  Preferencias({this.almacen, this.avisos}) {
    letraGrande = _leer(_claveLetraGrande);
    altoContraste = _leer(_claveAltoContraste);
    _favoritos.addAll(_leerIds(_claveFavoritos));
    _preciosVistos.addAll(_leerPrecios(_clavePreciosVistos));
    urlApi = almacen?.leer(_claveUrlApi) ?? '';
    aperturas = int.tryParse(almacen?.leer(_claveAperturas) ?? '') ?? 0;
    ultimaCalificacion = DateTime.tryParse(almacen?.leer(_claveUltimaCalificacion) ?? '');
  }

  static const _claveLetraGrande = 'letra_grande';
  static const _claveAltoContraste = 'alto_contraste';
  static const _claveFavoritos = 'favoritos';
  static const _clavePreciosVistos = 'precios_vistos';
  static const _claveUrlApi = 'url_api';
  static const _claveAperturas = 'aperturas';
  static const _claveUltimaCalificacion = 'ultima_calificacion';

  /// Dónde se guarda todo esto. Es público porque la sesión se guarda en el mismo sitio.
  final AlmacenLocal? almacen;

  /// Quién manda los avisos a la barra de notificaciones (HU-13). Null en las pruebas y cuando
  /// Firebase no está configurado: entonces los avisos solo se ven dentro de la aplicación.
  final AvisosDePrecio? avisos;

  /// Dirección del servidor, cuando el equipo la cambió a mano desde la app. Vacía significa la
  /// que trae la aplicación de fábrica.
  String urlApi = '';

  /// Guarda la dirección del servidor. Con el texto vacío se vuelve a la de fábrica.
  Future<void> cambiarUrlApi(String valor) async {
    urlApi = valor.trim();
    notifyListeners();
    await almacen?.guardar(_claveUrlApi, urlApi);
  }

  /// Cuántas veces se ha abierto la aplicación. Sirve para no pedirle una calificación a alguien
  /// que acaba de instalarla y todavía no ha usado nada que calificar.
  int aperturas = 0;

  /// Cuándo se preguntó por última vez. No se vuelve a preguntar hasta que pase el plazo.
  DateTime? ultimaCalificacion;

  /// Cuenta una apertura de la aplicación. No avisa a las pantallas: no cambia nada que se vea.
  Future<void> contarApertura() async {
    aperturas++;
    await almacen?.guardar(_claveAperturas, '$aperturas');
  }

  /// Deja constancia de que ya se preguntó, haya contestado o no: quien cerró la ventana sin
  /// calificar tampoco quiere verla otra vez mañana.
  Future<void> anotarCalificacionPedida(DateTime cuando) async {
    ultimaCalificacion = cuando;
    await almacen?.guardar(_claveUltimaCalificacion, cuando.toIso8601String());
  }

  /// Todo el texto más grande, para quien ve poco o usa el celular al sol.
  bool letraGrande = false;

  /// Fondo blanco, bordes marcados y texto más oscuro, sin figuras de adorno.
  bool altoContraste = false;

  /// Los productos que el productor sigue ("mis cultivos"), por id. Son los que él cultiva o
  /// compra, y los que quiere ver primero: la lista de precios deja de ser un catálogo suelto.
  final Set<int> _favoritos = {};

  Set<int> get favoritos => Set.unmodifiable(_favoritos);

  bool esFavorito(int productoId) => _favoritos.contains(productoId);

  /// Al empezar a seguir un producto se guarda su precio actual como visto, para que el productor
  /// no reciba de inmediato un aviso por un cambio que ya estaba a la vista cuando lo marcó.
  Future<void> alternarFavorito(int productoId, {int? precioActual}) async {
    final dejaDeSeguirlo = _favoritos.remove(productoId);
    if (dejaDeSeguirlo) {
      _preciosVistos.remove(productoId);
    } else {
      _favoritos.add(productoId);
      if (precioActual != null) _preciosVistos[productoId] = precioActual;
    }
    notifyListeners();
    await _guardarSeguidos();
    // El celular le avisa a Google qué productos sigue. El servidor no se entera.
    if (dejaDeSeguirlo) {
      await avisos?.dejarDeSeguir(productoId);
    } else {
      await avisos?.pedirPermiso();
      await avisos?.seguir(productoId);
    }
  }

  /// Vuelve a suscribir todos los productos seguidos.
  ///
  /// Se llama al arrancar: una suscripción se puede perder al reinstalar la aplicación, al
  /// borrar los datos o si no había internet cuando se marcó el favorito. Suscribirse dos veces
  /// al mismo tema no hace daño.
  Future<void> sincronizarAvisos() async {
    for (final productoId in _favoritos) {
      await avisos?.seguir(productoId);
    }
  }

  /// El último precio que el productor ya vio de cada producto, por id (HU-13).
  final Map<int, int> _preciosVistos = {};

  Map<int, int> get preciosVistos => Map.unmodifiable(_preciosVistos);

  /// Da por visto el precio de uno o varios productos: los avisos de esos cambios desaparecen.
  Future<void> marcarVistos(Map<int, int> precios) async {
    if (precios.isEmpty) return;
    _preciosVistos.addAll(precios);
    notifyListeners();
    await _guardarSeguidos();
  }

  Future<void> cambiarLetraGrande(bool valor) async {
    letraGrande = valor;
    notifyListeners();
    await _guardar(_claveLetraGrande, valor);
  }

  Future<void> cambiarAltoContraste(bool valor) async {
    altoContraste = valor;
    notifyListeners();
    await _guardar(_claveAltoContraste, valor);
  }

  bool _leer(String clave) => almacen?.leer(clave) == 'si';

  Iterable<int> _leerIds(String clave) =>
      (almacen?.leer(clave) ?? '').split(',').map(int.tryParse).whereType<int>();

  /// "1:120000,15:20000" -> {1: 120000, 15: 20000}
  Map<int, int> _leerPrecios(String clave) => {
        for (final par in (almacen?.leer(clave) ?? '').split(','))
          if (par.split(':') case [final id, final precio]
              when int.tryParse(id) != null && int.tryParse(precio) != null)
            int.parse(id): int.parse(precio),
      };

  Future<void> _guardarSeguidos() async {
    await almacen?.guardar(_claveFavoritos, _favoritos.join(','));
    await almacen?.guardar(
        _clavePreciosVistos, _preciosVistos.entries.map((e) => '${e.key}:${e.value}').join(','));
  }

  Future<void> _guardar(String clave, bool valor) async =>
      almacen?.guardar(clave, valor ? 'si' : 'no');
}
