import '../model/producto.dart';
import '../model/registro_precio.dart';
import 'consultar_precios.dart';

/// Un cambio de precio en un producto que el productor sigue (HU-13).
class Alerta {
  const Alerta({
    required this.producto,
    required this.unidad,
    required this.mercado,
    required this.precioAnterior,
    required this.precioNuevo,
    required this.fecha,
  });

  final Producto producto;
  final Unidad unidad;
  final Mercado mercado;

  /// El precio que el productor vio la última vez.
  final int precioAnterior;
  final int precioNuevo;
  final DateTime fecha;

  bool get subio => precioNuevo > precioAnterior;

  /// Cuánto cambió, en tanto por uno: 0,1 es un diez por ciento más caro.
  double get variacion => (precioNuevo - precioAnterior) / precioAnterior;
}

/// Avisa cuándo cambió el precio de un producto que el productor sigue (HU-13).
///
/// Compara el último precio de cada producto seguido con el que el productor ya había visto. No
/// hay servidor empujando avisos: la comparación se hace en el celular cada vez que la aplicación
/// consulta precios, que es lo que la app ya hace al abrirse y al deslizar hacia abajo.
class ConsultarAlertas {
  /// [preciosVistos] es, por id de producto, el último precio que el productor ya vio.
  ///
  /// Un producto que todavía no se ha visto no genera alerta: no hay con qué comparar, y la
  /// primera vez el productor se encontraría la pantalla llena de avisos que no pidió.
  static List<Alerta> deSeguidos(
    List<RegistroPrecio> registros, {
    required Set<int> seguidos,
    required Map<int, int> preciosVistos,
  }) {
    final alertas = <Alerta>[];
    for (final registro in ConsultarPrecios.ultimoPorProducto(registros)) {
      if (!seguidos.contains(registro.producto.id)) continue;
      final visto = preciosVistos[registro.producto.id];
      if (visto == null || visto == registro.precio) continue;
      alertas.add(Alerta(
        producto: registro.producto,
        unidad: registro.unidad,
        mercado: registro.mercado,
        precioAnterior: visto,
        precioNuevo: registro.precio,
        fecha: registro.fecha,
      ));
    }
    // El cambio más fuerte primero: es el que puede cambiarle la decisión al productor.
    alertas.sort((a, b) => b.variacion.abs().compareTo(a.variacion.abs()));
    return alertas;
  }
}
