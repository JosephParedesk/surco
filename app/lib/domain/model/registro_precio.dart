import 'producto.dart';

/// Cómo cambió el precio frente al anterior del mismo producto, mercado y unidad.
enum Tendencia { subio, igual, bajo }

class RegistroPrecio {
  const RegistroPrecio({
    required this.id,
    required this.producto,
    required this.mercado,
    required this.unidad,
    required this.precio,
    required this.tendencia,
    required this.reportadoPor,
    required this.fecha,
    this.usuarioId,
  });
  final int id;
  final Producto producto;
  final Mercado mercado;
  final Unidad unidad;
  final int precio;
  final Tendencia tendencia;
  final String reportadoPor;
  final DateTime fecha;

  /// Quien lo reportó, por id. Sirve para saber cuáles son míos y puedo corregir o borrar (HU-15).
  /// Es nulo si el servidor no lo envio.
  final int? usuarioId;

  bool esDe(int? idUsuario) => usuarioId != null && usuarioId == idUsuario;
}
