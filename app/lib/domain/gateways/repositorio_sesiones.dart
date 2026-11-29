import '../model/sesion.dart';

/// Lo que el negocio necesita para las cuentas y la sesión.
abstract interface class RepositorioSesiones {
  Future<Sesion> iniciarSesion(String telefono, String clave);

  /// [autorizaDatos] es la autorización de tratamiento de datos personales (HU-09): el servidor
  /// no crea la cuenta sin ella.
  Future<Sesion> crearCuenta(String nombre, String telefono, String clave, {required bool autorizaDatos});
}
