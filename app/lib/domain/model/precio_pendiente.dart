import 'registro_precio.dart';

/// HU-12: un precio que el productor guardó sin señal y que todavía no ha llegado al servidor.
///
/// Guarda ids y no objetos del catálogo porque vive en el almacenamiento del celular, como texto,
/// hasta que vuelva la conexión; puede ser al día siguiente, con el catálogo ya actualizado.
class PrecioPendiente {
  const PrecioPendiente({
    required this.clave,
    required this.usuarioId,
    required this.productoId,
    required this.mercadoId,
    required this.unidadId,
    required this.precio,
    required this.guardadoEn,
    this.tendencia,
  });

  /// La misma en todos los intentos de envío: es lo que evita que el precio quede dos veces.
  final String clave;

  /// Quién lo guardó. Si en el celular entra otra persona, este precio no sale a nombre de ella.
  final int usuarioId;

  final int productoId;
  final int mercadoId;
  final int unidadId;
  final int precio;
  final Tendencia? tendencia;

  /// Cuándo lo guardó el productor, que es cuándo lo vendió; no cuándo volvió la señal.
  final DateTime guardadoEn;

  Map<String, Object?> aJson() => {
        'clave': clave,
        'usuarioId': usuarioId,
        'productoId': productoId,
        'mercadoId': mercadoId,
        'unidadId': unidadId,
        'precio': precio,
        'tendencia': tendencia?.name,
        'guardadoEn': guardadoEn.toIso8601String(),
      };

  factory PrecioPendiente.desdeJson(Map<String, dynamic> json) => PrecioPendiente(
        clave: json['clave'] as String,
        usuarioId: json['usuarioId'] as int,
        productoId: json['productoId'] as int,
        mercadoId: json['mercadoId'] as int,
        unidadId: json['unidadId'] as int,
        precio: json['precio'] as int,
        tendencia: Tendencia.values.where((t) => t.name == json['tendencia']).firstOrNull,
        guardadoEn: DateTime.parse(json['guardadoEn'] as String),
      );
}
