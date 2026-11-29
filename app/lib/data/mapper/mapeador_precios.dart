import '../../domain/model/catalogo.dart';
import '../../domain/model/registro_precio.dart';

/// Convierte el JSON de la API en modelos del dominio.
class MapeadorPrecios {
  const MapeadorPrecios._();

  static const _tendencias = {'SUBE': Tendencia.subio, 'BAJA': Tendencia.bajo, 'IGUAL': Tendencia.igual};

  static String? tendenciaApi(Tendencia? tendencia) => switch (tendencia) {
        Tendencia.subio => 'SUBE',
        Tendencia.bajo => 'BAJA',
        Tendencia.igual => 'IGUAL',
        null => null,
      };

  /// null si el precio apunta a un producto, mercado o unidad que no está en el catálogo cargado.
  static RegistroPrecio? desdeJson(Object? item, Catalogo catalogo) {
    final json = item as Map<String, dynamic>;
    final producto = catalogo.productoPorId(json['productoId']);
    final mercado = catalogo.mercadoPorId(json['mercadoId']);
    final unidad = catalogo.unidadPorId(json['unidadId']);
    if (producto == null || mercado == null || unidad == null) return null;
    return RegistroPrecio(
      id: json['id'] as int,
      producto: producto,
      mercado: mercado,
      unidad: unidad,
      precio: json['precio'] as int,
      tendencia: _tendencias[json['tendencia'] as String] ?? Tendencia.igual,
      usuarioId: json['usuarioId'] as int?,
      reportadoPor: json['reportadoPor'] as String? ?? 'Productor',
      fecha: DateTime.parse(json['fecha'] as String).toLocal(),
    );
  }
}
