import 'dart:convert';

import '../../domain/gateways/almacen_local.dart';
import '../../domain/gateways/repositorio_catalogo.dart';
import '../../domain/model/catalogo.dart';
import '../../domain/model/error_app.dart';
import '../../domain/model/producto.dart';
import '../../domain/model/sesion.dart';
import '../mapper/mapeador_catalogo.dart';
import 'cliente_api.dart';

/// Implementa el gateway del catálogo contra la API REST (HU-14).
class CatalogoApi implements RepositorioCatalogo {
  /// Con [almacen] guarda una copia del último catálogo que trajo.
  const CatalogoApi(this._api, [this._almacen]);
  final ClienteApi _api;
  final AlmacenLocal? _almacen;

  static const _copia = 'catalogo_copia';

  /// Sin señal devuelve la última copia: quien abre la aplicación en el mercado sin internet
  /// todavía puede elegir el producto y dejar el precio guardado en el celular (HU-12).
  @override
  Future<Catalogo> consultar() async {
    final almacen = _almacen;
    try {
      final json = await _api.enviar('GET', '/api/catalogo');
      final catalogo = MapeadorCatalogo.desdeJson(json);
      await almacen?.guardar(_copia, jsonEncode(json));
      return catalogo;
    } on SinConexionException {
      final copia = almacen?.leer(_copia);
      if (copia == null) rethrow;
      return MapeadorCatalogo.desdeJson(jsonDecode(copia));
    }
  }

  @override
  Future<Producto> crearProducto({
    required Catalogo catalogo,
    required Sesion sesion,
    required String nombre,
    required Categoria categoria,
    required Unidad unidadPorDefecto,
    required String emoji,
  }) async {
    final data = await _api.enviar('POST', '/api/productos', token: sesion.token, body: {
      'nombre': nombre,
      'categoriaId': categoria.id,
      'unidadDefectoId': unidadPorDefecto.id,
      'emoji': emoji,
    });
    // La respuesta puede ser un producto que ya existía, con otra categoría o unidad.
    return MapeadorCatalogo.producto(data, catalogo.categorias, catalogo.unidades) ??
        MapeadorCatalogo.producto(data, [categoria], [unidadPorDefecto])!;
  }
}
