import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import '../domain/model/texto.dart';

/// Backend falso en memoria con los mismos endpoints y respuestas que la API Spring Boot.
class ApiFalsa {
  final usuarios = <Map<String, Object?>>[
    {'id': 1, 'nombre': 'Don Efraín', 'telefono': '3001234567', 'clave': '123456', 'esAdmin': false},
  ];
  final precios = <Map<String, Object?>>[]; // más recientes primero
  final productos = <Map<String, Object?>>[
    {'id': 1, 'nombre': 'Papa', 'emoji': '🥔', 'categoriaId': 1, 'unidadDefectoId': 4, 'creadoPor': null},
    {'id': 6, 'nombre': 'Mazorca', 'emoji': '🌽', 'categoriaId': 4, 'unidadDefectoId': 4, 'creadoPor': null},
    {'id': 15, 'nombre': 'Hortensia', 'emoji': '💐', 'categoriaId': 5, 'unidadDefectoId': 3, 'creadoPor': null},
  ];
  final categorias = <Map<String, Object?>>[
    {'id': 1, 'nombre': 'Tubérculos', 'emoji': '🥔'},
    {'id': 4, 'nombre': 'Café y granos', 'emoji': '☕'},
    {'id': 5, 'nombre': 'Flores', 'emoji': '🌸'},
  ];
  final unidades = <Map<String, Object?>>[
    {'id': 3, 'singular': 'canastilla', 'plural': 'canastillas'},
    {'id': 4, 'singular': 'bulto', 'plural': 'bultos'},
  ];
  final mercados = <Map<String, Object?>>[
    {'id': 1, 'nombre': 'Plaza de Mercado de Valle Alto', 'direccion': null},
    {'id': 4, 'nombre': 'Acopio de la vereda', 'direccion': null},
  ];
  final palabrasEmoji = <String, String>{'papa': '🥔', 'mazorca': '🌽', 'mora': '🫐', 'uchuva': '🍊'};

  /// Resumen de uso de mentiras para el panel de monitoreo. Los números son verosímiles para un
  /// piloto de unas pocas semanas, no reales.
  Map<String, Object?> metricas = {
    'eventos': 1842,
    'dispositivos': 23,
    'conCuenta': 486,
    'porTipo': [
      {'etiqueta': 'VER_PRODUCTO', 'veces': 612},
      {'etiqueta': 'ABRIR_APP', 'veces': 340},
      {'etiqueta': 'FILTRAR', 'veces': 295},
      {'etiqueta': 'BUSCAR', 'veces': 188},
      {'etiqueta': 'COMPARTIR', 'veces': 141},
      {'etiqueta': 'REGISTRAR_PRECIO', 'veces': 118},
      {'etiqueta': 'SEGUIR_PRODUCTO', 'veces': 64},
      {'etiqueta': 'ABRIR_AYUDA', 'veces': 46},
      {'etiqueta': 'DESCARGAR_INFORME', 'veces': 21},
      {'etiqueta': 'INICIAR_SESION', 'veces': 17},
    ],
    'productosConsultados': [
      {'etiqueta': 'Papa', 'veces': 148},
      {'etiqueta': 'Tomate', 'veces': 112},
      {'etiqueta': 'Café', 'veces': 96},
      {'etiqueta': 'Mora', 'veces': 71},
      {'etiqueta': 'Arracacha', 'veces': 58},
      {'etiqueta': 'Fresa', 'veces': 44},
      {'etiqueta': 'Cebolla', 'veces': 39},
      {'etiqueta': 'Zanahoria', 'veces': 25},
    ],
    'productosCompartidos': [
      {'etiqueta': 'Papa', 'veces': 41},
      {'etiqueta': 'Café', 'veces': 33},
      {'etiqueta': 'Tomate', 'veces': 28},
      {'etiqueta': 'Mora', 'veces': 19},
      {'etiqueta': 'Arracacha', 'veces': 12},
    ],
    'filtrosUsados': [
      {'etiqueta': 'mercado', 'veces': 103},
      {'etiqueta': 'producto', 'veces': 88},
      {'etiqueta': 'solo mis cultivos', 'veces': 52},
      {'etiqueta': 'unidad', 'veces': 31},
      {'etiqueta': 'quién reportó', 'veces': 21},
    ],
    'calificaciones': [
      {'funcionalidad': 'consultar_precios', 'promedio': 4.6, 'votos': 14},
      {'funcionalidad': 'registrar_precio', 'promedio': 4.1, 'votos': 9},
      {'funcionalidad': 'compartir', 'promedio': 4.8, 'votos': 6},
      {'funcionalidad': 'buscar', 'promedio': 3.4, 'votos': 5},
    ],
    'comentarios': [
      {
        'funcionalidad': 'buscar',
        'estrellas': 3,
        'comentario': 'No encontré la uchuva, tuve que agregarla yo.',
        'fecha': '2026-10-14T15:20:00Z',
      },
      {
        'funcionalidad': 'consultar_precios',
        'estrellas': 5,
        'comentario': 'Muy buena, ya no tengo que llamar a preguntar a la plaza.',
        'fecha': '2026-10-12T11:05:00Z',
      },
      {
        'funcionalidad': 'registrar_precio',
        'estrellas': 4,
        'comentario': 'La letra grande me sirve mucho, pero el teclado tapa el precio.',
        'fecha': '2026-10-10T18:40:00Z',
      },
    ],
  };

  /// Lo que la aplicación reportó sobre su propio uso. La demostración y las pruebas lo reciben
  /// igual que el servidor real, para que el monitoreo no se caiga cuando no hay backend.
  final eventos = <Map<String, dynamic>>[];
  final calificaciones = <Map<String, dynamic>>[];

  bool sinRed = false;

  /// El siguiente precio se guarda pero la respuesta no llega, como cuando la señal se cae justo
  /// después de enviar (HU-12).
  bool perderRespuesta = false;

  final peticiones = <http.Request>[];

  late final http.Client client = MockClient(_atender);

  /// [usuarioId] es el autor: por defecto el usuario 1, que es con el que se inicia sesión en
  /// las pruebas, para que el precio salga en "Lo mío".
  void sembrarPrecio(int productoId, int mercadoId, int unidadId, int precio, String tendencia,
      String reportadoPor, DateTime fecha, {int usuarioId = 1}) {
    precios.add({
      'id': precios.length + 1,
      'productoId': productoId,
      'mercadoId': mercadoId,
      'unidadId': unidadId,
      'precio': precio,
      'tendencia': tendencia,
      'usuarioId': usuarioId,
      'reportadoPor': reportadoPor,
      'fecha': fecha.toUtc().toIso8601String(),
    });
  }

  Future<http.Response> _atender(http.Request peticion) async {
    peticiones.add(peticion);
    if (sinRed) throw http.ClientException('Sin red');
    final cuerpo = peticion.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(peticion.body) as Map<String, dynamic>;

    switch ('${peticion.method} ${peticion.url.path}') {
      case 'GET /api/catalogo':
        return _json(200, {
          'categorias': categorias,
          'unidades': unidades,
          'mercados': mercados,
          'productos': productos,
          'palabrasEmoji': palabrasEmoji,
        });
      case 'GET /api/precios':
        return _json(200, precios);
      case 'POST /api/auth/login':
        final usuario = usuarios
            .where((u) => u['telefono'] == cuerpo['telefono'] && u['clave'] == cuerpo['clave'])
            .firstOrNull;
        return usuario == null
            ? _json(401, {'mensaje': 'Número o contraseña incorrectos.'})
            : _sesion(usuario, 200);
      case 'POST /api/auth/registro':
        // Como el servidor real (HU-09): sin autorización de datos no hay cuenta.
        if (cuerpo['autorizaDatos'] != true) {
          return _json(400, {'mensaje': 'Debe autorizar el tratamiento de sus datos para crear la cuenta.'});
        }
        if (usuarios.any((u) => u['telefono'] == cuerpo['telefono'])) {
          return _json(409, {'mensaje': 'Ya existe una cuenta con ese celular.'});
        }
        final usuario = {
          'id': usuarios.length + 1,
          'nombre': cuerpo['nombre'],
          'telefono': cuerpo['telefono'],
          'clave': cuerpo['clave'],
        };
        usuarios.add(usuario);
        return _sesion(usuario, 201);
      case 'POST /api/productos':
        final usuario = _usuarioDe(peticion);
        if (usuario == null) return http.Response('', 401);
        // Como el servidor real: si ya existe con ese nombre normalizado, devuelve el que estaba.
        final buscado = normalizar(cuerpo['nombre'] as String);
        final existente = productos.where((p) => normalizar(p['nombre'] as String) == buscado).firstOrNull;
        if (existente != null) return _json(201, existente);
        final producto = {
          'id': 100 + productos.length,
          'nombre': (cuerpo['nombre'] as String).trim(),
          'emoji': cuerpo['emoji'],
          'categoriaId': cuerpo['categoriaId'],
          'unidadDefectoId': cuerpo['unidadDefectoId'],
          'creadoPor': usuario['id'],
        };
        productos.add(producto);
        return _json(201, producto);
      case 'GET /api/admin/cuentas':
        final quien = _usuarioDe(peticion);
        if (quien == null) return http.Response('', 401);
        if (quien['esAdmin'] != true) return _sinPermiso();
        return _json(200, [
          for (final u in usuarios)
            {
              'id': u['id'],
              'nombre': u['nombre'],
              'telefono': u['telefono'],
              'fechaCreacion': fechaDeCreacion.toUtc().toIso8601String(),
              'autorizoDatos': true,
              'politicaVersion': '2026-10',
              'esAdmin': u['esAdmin'] == true,
              'precios': precios.where((p) => p['usuarioId'] == u['id']).length,
            },
        ]);
      case 'POST /api/admin/cuentas':
        final quien = _usuarioDe(peticion);
        if (quien == null) return http.Response('', 401);
        if (quien['esAdmin'] != true) return _sinPermiso();
        if (cuerpo['autorizacionFirmada'] != true) {
          return _json(400,
              {'mensaje': 'Debe autorizar el tratamiento de sus datos para crear la cuenta.'});
        }
        if (usuarios.any((u) => u['telefono'] == cuerpo['telefono'])) {
          return _json(409, {'mensaje': 'Ya existe una cuenta con ese celular.'});
        }
        final creado = {
          'id': usuarios.length + 1,
          'nombre': cuerpo['nombre'],
          'telefono': cuerpo['telefono'],
          'clave': cuerpo['clave'],
          'esAdmin': false,
        };
        usuarios.add(creado);
        return _json(201, {
          'id': creado['id'],
          'nombre': creado['nombre'],
          'telefono': creado['telefono'],
          'fechaCreacion': fechaDeCreacion.toUtc().toIso8601String(),
          'autorizoDatos': true,
          'esAdmin': false,
          'precios': 0,
        });
      case 'GET /api/admin/metricas':
        // Cualquier sesión del servidor falso ve el panel: aquí no hay cuentas administradoras,
        // y el objetivo es poder mostrarlo y probarlo sin levantar el backend.
        return _usuarioDe(peticion) == null ? http.Response('', 401) : _json(200, metricas);
      case 'POST /api/eventos':
        eventos.add(cuerpo);
        return http.Response('', 202);
      case 'POST /api/calificaciones':
        calificaciones.add(cuerpo);
        return _json(201, cuerpo);
      case 'POST /api/precios':
        final usuario = _usuarioDe(peticion);
        if (usuario == null) return http.Response('', 401);
        if ((cuerpo['precio'] as int? ?? 0) <= 0) return _json(400, {'mensaje': 'El precio debe ser mayor que cero.'});
        // HU-12: igual que el servidor, una clave que ya llegó devuelve el precio que ya estaba.
        final clave = cuerpo['claveEnvio'];
        final yaLlego = clave == null
            ? null
            : precios.where((p) => p['claveEnvio'] == clave && p['usuarioId'] == usuario['id']).firstOrNull;
        final precio = yaLlego ??
            {
              'id': precios.length + 1,
              'productoId': cuerpo['productoId'],
              'mercadoId': cuerpo['mercadoId'],
              'unidadId': cuerpo['unidadId'],
              'precio': cuerpo['precio'],
              'tendencia': cuerpo['tendencia'] ?? 'IGUAL',
              'usuarioId': usuario['id'],
              'reportadoPor': usuario['nombre'],
              'fecha': cuerpo['vendidoEn'] ?? DateTime.now().toUtc().toIso8601String(),
              'claveEnvio': ?clave,
            };
        if (yaLlego == null) precios.insert(0, precio);
        if (perderRespuesta) {
          perderRespuesta = false;
          throw http.ClientException('Se cayó la señal antes de la respuesta');
        }
        return _json(201, precio);
    }

    // Corregir y borrar un precio propio (HU-15): la ruta lleva el id, así que no entra en el
    // switch de arriba.
    final partes = peticion.url.pathSegments;
    if (partes.length == 3 && partes[0] == 'api' && partes[1] == 'precios') {
      final usuario = _usuarioDe(peticion);
      if (usuario == null) return http.Response('', 401);
      final id = int.tryParse(partes[2]);
      final precio = precios.where((p) => p['id'] == id).firstOrNull;
      if (precio == null) return _json(404, {'mensaje': 'Ese precio ya no existe.'});
      if (precio['usuarioId'] != usuario['id']) {
        return _json(403, {'mensaje': 'Solo puede corregir o borrar los precios que usted reportó.'});
      }
      if (peticion.method == 'PUT') {
        precio['precio'] = cuerpo['precio'];
        if (cuerpo['tendencia'] != null) precio['tendencia'] = cuerpo['tendencia'];
        return _json(200, precio);
      }
      if (peticion.method == 'DELETE') {
        precios.remove(precio);
        return http.Response('', 204);
      }
    }
    return http.Response('', 404);
  }

  /// Fecha fija para que las pruebas que miran la lista de cuentas no dependan del reloj.
  DateTime fechaDeCreacion = DateTime(2026, 10, 1, 9);

  http.Response _sinPermiso() =>
      _json(403, {'mensaje': 'Esta sección es solo para administradores.'});

  Map<String, Object?>? _usuarioDe(http.Request peticion) =>
      usuarios.where((u) => peticion.headers['Authorization'] == 'Bearer token-${u['id']}').firstOrNull;

  http.Response _sesion(Map<String, Object?> usuario, int estado) => _json(estado, {
        'token': 'token-${usuario['id']}',
        'usuario': {'id': usuario['id'], 'nombre': usuario['nombre'], 'telefono': usuario['telefono']},
      });

  // Como Spring: JSON en UTF-8 sin charset en el Content-Type.
  http.Response _json(int estado, Object cuerpo) =>
      http.Response.bytes(utf8.encode(jsonEncode(cuerpo)), estado, headers: {'content-type': 'application/json'});
}
