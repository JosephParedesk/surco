import 'usuario.dart';

/// Productor con sesión iniciada y el token que la API exige para registrar precios.
class Sesion {
  const Sesion({required this.token, required this.usuario});
  final String token;
  final Usuario usuario;
}
