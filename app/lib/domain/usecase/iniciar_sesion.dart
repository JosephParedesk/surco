import '../gateways/repositorio_sesiones.dart';
import '../model/sesion.dart';

/// HU-05: entrar con el número de celular y la contraseña.
class IniciarSesion {
  const IniciarSesion(this._sesiones);
  final RepositorioSesiones _sesiones;

  Future<Sesion> ejecutar(String telefono, String clave) =>
      _sesiones.iniciarSesion(soloNumeros(telefono), clave);

  /// El productor puede escribir el celular con espacios o guiones.
  static String soloNumeros(String telefono) => telefono.replaceAll(RegExp(r'\D'), '');
}
