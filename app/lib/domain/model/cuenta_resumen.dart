import 'usuario.dart';

/// Una cuenta vista desde el panel de administración.
///
/// Incluye la constancia de la autorización de datos porque esta lista es, en la práctica, el
/// registro con el que se demuestra el cumplimiento de la Ley 1581: quién autorizó y cuándo.
class CuentaResumen {
  const CuentaResumen({
    required this.usuario,
    required this.fechaCreacion,
    required this.autorizoDatos,
    required this.esAdmin,
    required this.precios,
    this.politicaVersion,
  });

  final Usuario usuario;
  final DateTime fechaCreacion;
  final bool autorizoDatos;
  final bool esAdmin;

  /// Cuántos precios ha reportado. Dice quién está participando de verdad.
  final int precios;

  final String? politicaVersion;
}
