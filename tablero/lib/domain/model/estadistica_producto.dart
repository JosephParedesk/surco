import 'producto.dart';
import 'registro_precio.dart';

/// Resumen de lo que ha pasado con el precio de un producto (HU-10).
class EstadisticaProducto {
  const EstadisticaProducto({
    required this.producto,
    required this.unidad,
    required this.reportes,
    required this.reportantes,
    required this.masBarato,
    required this.masCaro,
    required this.ultimo,
    required this.promedio,
    required this.mediana,
    required this.atipicos,
    required this.variacionSemanal,
  });

  final Producto producto;

  /// Unidad en que se compara: no tiene sentido mezclar el precio de un bulto con el de un kilo.
  final Unidad unidad;

  /// Cuántas veces la comunidad ha reportado un precio de este producto.
  final int reportes;

  /// Cuántas personas distintas lo han reportado: un precio que confirman tres vecinos vale más
  /// que tres reportes de la misma persona (HU-11).
  final int reportantes;

  /// Precio más bajo registrado, con su fecha y su mercado.
  final RegistroPrecio masBarato;

  /// Precio más alto registrado, con su fecha y su mercado.
  final RegistroPrecio masCaro;

  /// Precio más reciente.
  final RegistroPrecio ultimo;

  /// Promedio de todos los precios reportados, redondeado a pesos.
  final int promedio;

  /// Precio del medio. No se deja llevar por un cero de más al digitar, como sí le pasa al promedio.
  final int mediana;

  /// Precios que se salen del rango razonable (más de 1,5 veces el rango intercuartílico).
  /// No se borran: se muestran marcados, porque pueden ser un error de digitación o un dato real raro.
  final List<RegistroPrecio> atipicos;

  /// Cuánto cambió el precio frente a la semana anterior, en tanto por uno (0,12 = subió 12 %).
  /// Es `null` cuando no hay con qué comparar.
  final double? variacionSemanal;

  /// Diferencia entre el precio más alto y el más bajo: qué tanto varía según el mercado y el día.
  int get diferencia => masCaro.precio - masBarato.precio;

  /// Con menos de cinco reportes un dato mal digitado se lleva el promedio por delante; en ese caso
  /// se muestra la mediana, que aguanta mejor.
  bool get pocosReportes => reportes < 5;

  /// El precio que se le muestra a la gente: mediana si hay pocos reportes, promedio si hay varios.
  int get precioTipico => pocosReportes ? mediana : promedio;

  bool esAtipico(RegistroPrecio registro) => atipicos.any((a) => a.id == registro.id);
}
