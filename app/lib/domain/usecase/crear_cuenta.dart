import '../gateways/repositorio_sesiones.dart';
import '../model/error_app.dart';
import '../model/sesion.dart';
import 'iniciar_sesion.dart';

/// HU-06: crear la cuenta del productor; queda con sesión iniciada.
class CrearCuenta {
  const CrearCuenta(this._sesiones);
  final RepositorioSesiones _sesiones;

  /// [autorizaDatos] es la autorización de tratamiento de datos personales (HU-09). Sin ella no
  /// se crea la cuenta, y ni siquiera se le pregunta al servidor: el nombre del productor queda
  /// visible para toda la comunidad junto a los precios que reporta.
  Future<Sesion> ejecutar(String nombre, String telefono, String clave,
      {required bool autorizaDatos}) async {
    if (!autorizaDatos) {
      throw const ErrorApp('Debe autorizar el tratamiento de sus datos para crear la cuenta.');
    }
    return _sesiones.crearCuenta(
      nombre.trim(),
      IniciarSesion.soloNumeros(telefono),
      clave,
      autorizaDatos: true,
    );
  }
}
