import '../gateways/repositorio_admin.dart';
import '../model/cuenta_resumen.dart';
import '../model/sesion.dart';
import '../model/usuario.dart';

/// Las tareas del equipo del proyecto: crear cuentas, verlas y devolverle el acceso a quien
/// olvidó su contraseña.
class AdministrarCuentas {
  const AdministrarCuentas(this._admin);
  final RepositorioAdmin _admin;

  /// Lo mínimo que debe tener una contraseña. Es el mismo largo que exige el servidor.
  static const largoMinimoClave = 6;

  Future<List<CuentaResumen>> listar(Sesion sesion) => _admin.cuentas(sesion);

  Future<Usuario> crear({
    required Sesion sesion,
    required String nombre,
    required String telefono,
    required String clave,
    required bool autorizacionFirmada,
  }) =>
      _admin.crearCuenta(
        sesion: sesion,
        nombre: nombre.trim(),
        telefono: telefono.replaceAll(' ', '').trim(),
        clave: clave,
        autorizacionFirmada: autorizacionFirmada,
      );

  Future<void> restablecerClave({
    required Sesion sesion,
    required CuentaResumen cuenta,
    required String clave,
  }) =>
      _admin.restablecerClave(
        sesion: sesion,
        idUsuario: cuenta.usuario.id,
        clave: clave,
      );

  Future<void> borrarPrecio({required Sesion sesion, required int idPrecio}) =>
      _admin.borrarPrecio(sesion: sesion, idPrecio: idPrecio);
}
