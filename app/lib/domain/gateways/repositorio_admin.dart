import '../model/cuenta_resumen.dart';
import '../model/sesion.dart';
import '../model/usuario.dart';

/// Lo que puede hacer el equipo del proyecto y nadie más.
///
/// El servidor verifica el permiso en cada petición; que la aplicación muestre u oculte la
/// sección es una comodidad, no la medida de seguridad.
abstract interface class RepositorioAdmin {
  /// @throws SinPermisoException si la cuenta no es administradora.
  Future<List<CuentaResumen>> cuentas(Sesion sesion);

  Future<Usuario> crearCuenta({
    required Sesion sesion,
    required String nombre,
    required String telefono,
    required String clave,
    required bool autorizacionFirmada,
  });

  Future<void> restablecerClave({
    required Sesion sesion,
    required int idUsuario,
    required String clave,
  });

  Future<void> borrarPrecio({required Sesion sesion, required int idPrecio});
}
