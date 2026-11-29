import 'dart:math';

import 'package:flutter/material.dart';

import 'data/local/almacen_preferencias.dart';
import 'dependencias.dart';
import 'estado/preferencias.dart';
import 'presentation/app.dart';
import 'pruebas/api_falsa.dart';

/// La app contra un servidor falso, para tomar las capturas del manual de usuario y para mostrarla
/// sin necesidad de levantar la API ni PostgreSQL.
///
///     flutter run -t lib/main_demo.dart
///     flutter build apk --release -t lib/main_demo.dart
///
/// Los precios salen de una semilla fija, así que son los mismos en cada corrida; lo único que se
/// mueve son las fechas, que cuelgan del arranque para que la demostración no enseñe precios de
/// hace una semana ni deje un precio recién registrado por delante del reloj de la aplicación.
/// Los mercados son los cinco de Valle Alto y los productos son los que tienen dibujo propio, así
/// que se ve la app con sus iconos y no con las figuras genéricas.
///
/// Los ajustes y los productos marcados sí se guardan en el celular; Firebase no se prende, porque
/// la demostración tiene que servir sin red.
///
/// La sesión, en cambio, no se le pasa al estado a propósito: el almacén es el mismo que usa la
/// aplicación de verdad y su token no vale contra el servidor falso. Así la demostración empieza
/// siempre sin sesión, que es por donde se quiere empezar a mostrarla.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferencias = Preferencias(almacen: await AlmacenPreferencias.abrir());
  runApp(SurcoApp(
    estado: crearEstado(client: servidorDeDemostracion().client, urlApi: 'http://demo'),
    preferencias: preferencias,
  ));
}

/// Momento en que "se está mirando" la app: el arranque. Las tres semanas de precios se siembran
/// hacia atrás desde aquí, así que el más reciente siempre es de hoy.
final fechaDemo = DateTime.now();

/// Producto, categoría, unidad y precio de referencia en pesos.
const _canasta = [
  (1, 'Papa', '🥔', 1, 4, 95000),
  (2, 'Yuca', '🍠', 1, 4, 70000),
  (3, 'Arracacha', '🥕', 1, 4, 110000),
  (4, 'Café', '☕', 4, 5, 250000),
  (6, 'Mazorca', '🌽', 4, 4, 60000),
  (7, 'Mora', '🫐', 2, 3, 42000),
  (8, 'Fresa', '🍓', 2, 3, 38000),
  (11, 'Tomate', '🍅', 3, 3, 45000),
  (12, 'Cebolla', '🧅', 3, 4, 30000),
  (13, 'Zanahoria', '🥕', 3, 4, 35000),
  (15, 'Hortensia', '💐', 5, 3, 20000),
  (101, 'Aguacate', '🥑', 2, 3, 60000),
  (102, 'Lulo', '🍊', 2, 3, 48000),
  (103, 'Lechuga', '🥬', 3, 3, 22000),
  (104, 'Rosa', '🌹', 5, 7, 18000),
];

/// Los cinco puntos de venta de Valle Alto, con lo que paga cada uno frente a la plaza principal.
const _mercados = [
  (1, 'Plaza de Mercado de Valle Alto', 1.00),
  (2, 'Mercado Campesino del Parque', 0.97),
  (3, 'Central de Abastos', 1.06),
  (4, 'Acopio de la vereda', 0.90),
  (8, 'Venta en la finca', 0.85),
];

const _quienes = [
  'Rosa Delgado', 'Efraín Castro', 'Luz Marina Páez', 'Jorge Ávila', 'Marleny Rozo',
  'Hernando Pulido', 'Blanca Nieto', 'Gustavo Beltrán', 'Omaira Cifuentes', 'Arnulfo Garzón',
];

/// Backend falso con tres semanas de precios simulados.
ApiFalsa servidorDeDemostracion() {
  final azar = Random(2026);
  final api = ApiFalsa();
  _catalogo(api);

  for (var dia = 20; dia >= 0; dia--) {
    for (final (producto, _, _, _, unidad, base) in _canasta) {
      if (azar.nextInt(100) < 40) continue;
      for (final (mercado, _, factor) in _mercados) {
        if (azar.nextInt(100) < 52) continue;
        final tendenciaMes = 1 + (20 - dia) / 20 * 0.12;
        final ruido = 1 + (azar.nextInt(140) - 70) / 1000;
        final precio = (base * factor * tendenciaMes * ruido / 500).round() * 500;
        final anterior = api.precios
            .where((p) => p['productoId'] == producto && p['mercadoId'] == mercado)
            .firstOrNull?['precio'] as int?;
        final tendencia = anterior == null || precio == anterior
            ? 'IGUAL'
            : precio > anterior
                ? 'SUBE'
                : 'BAJA';
        api.sembrarPrecio(producto, mercado, unidad, precio, tendencia, _quienes[azar.nextInt(_quienes.length)],
            fechaDemo.subtract(Duration(days: dia, hours: azar.nextInt(8))));
      }
    }
  }

  // La API real devuelve los precios del más reciente al más antiguo; el backend falso los deja en
  // el orden en que se sembraron, así que aquí se ordena igual que el servidor de verdad.
  api.precios.sort((a, b) => (b['fecha'] as String).compareTo(a['fecha'] as String));
  return api;
}

/// El backend falso trae un catálogo mínimo para las pruebas. Aquí se completa con lo que hace
/// falta para que la demostración se parezca al catálogo del servidor.
void _catalogo(ApiFalsa api) {
  api.categorias.addAll([
    {'id': 2, 'nombre': 'Frutas', 'emoji': '🍓'},
    {'id': 3, 'nombre': 'Hortalizas', 'emoji': '🥕'},
  ]);
  api.unidades.addAll([
    {'id': 1, 'singular': 'kilo', 'plural': 'kilos'},
    {'id': 5, 'singular': 'arroba', 'plural': 'arrobas'},
    {'id': 7, 'singular': 'ramo', 'plural': 'ramos'},
  ]);
  for (final (id, nombre, _) in _mercados) {
    if (!api.mercados.any((m) => m['id'] == id)) {
      api.mercados.add({'id': id, 'nombre': nombre, 'direccion': null});
    }
  }
  for (final (id, nombre, emoji, categoria, unidad, _) in _canasta) {
    if (!api.productos.any((p) => p['id'] == id)) {
      api.productos.add({
        'id': id,
        'nombre': nombre,
        'emoji': emoji,
        'categoriaId': categoria,
        'unidadDefectoId': unidad,
        'creadoPor': null,
      });
    }
  }
}
