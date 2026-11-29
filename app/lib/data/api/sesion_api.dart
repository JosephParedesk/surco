import '../../domain/gateways/repositorio_sesiones.dart';
import '../../domain/model/sesion.dart';
import '../mapper/mapeador_sesion.dart';
import 'cliente_api.dart';

/// Implementa el gateway de sesión contra la API REST.
class SesionApi implements RepositorioSesiones {
  const SesionApi(this._api);
  final ClienteApi _api;

  @override
  Future<Sesion> iniciarSesion(String telefono, String clave) async => MapeadorSesion.desdeJson(
      await _api.enviar('POST', '/api/auth/login', body: {'telefono': telefono, 'clave': clave}));

  @override
  Future<Sesion> crearCuenta(String nombre, String telefono, String clave,
          {required bool autorizaDatos}) async =>
      MapeadorSesion.desdeJson(await _api.enviar('POST', '/api/auth/registro',
          body: {
            'nombre': nombre,
            'telefono': telefono,
            'clave': clave,
            'autorizaDatos': autorizaDatos,
          }));
}
