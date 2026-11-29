import '../gateways/repositorio_precios.dart';
import '../model/catalogo.dart';
import '../model/producto.dart';
import '../model/registro_precio.dart';

/// HU-01, HU-02, HU-03: traer los precios de la comunidad y organizarlos para consultarlos.
class ConsultarPrecios {
  const ConsultarPrecios(this._precios);
  final RepositorioPrecios _precios;

  /// [catalogo]: catálogo cargado, para resolver los id que devuelve el servidor
  Future<List<RegistroPrecio>> ejecutar(Catalogo catalogo) => _precios.ultimos(catalogo);

  /// Último precio de cada producto, más reciente primero.
  static List<RegistroPrecio> ultimoPorProducto(List<RegistroPrecio> registros) {
    final vistos = <int>{};
    return registros.where((r) => vistos.add(r.producto.id)).toList();
  }

  /// Historial de un producto, más reciente primero.
  static List<RegistroPrecio> historialDe(List<RegistroPrecio> registros, Producto producto) =>
      registros.where((r) => r.producto.id == producto.id).toList();
}
