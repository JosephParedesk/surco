import '../../domain/gateways/repositorio_admin.dart';
import '../../domain/model/cuenta_resumen.dart';
import '../../domain/model/sesion.dart';
import '../../domain/model/usuario.dart';
import 'cliente_api.dart';

/// Implementa el gateway de administración contra la API REST.
class AdminApi implements RepositorioAdmin {
  const AdminApi(this._api);
  final ClienteApi _api;

  @override
  Future<List<CuentaResumen>> cuentas(Sesion sesion) async {
    final data = await _api.enviar('GET', '/api/admin/cuentas', token: sesion.token) as List<dynamic>;
    return data.whereType<Map<String, dynamic>>().map(_desdeJson).toList();
  }

  @override
  Future<Usuario> crearCuenta({
    required Sesion sesion,
    required String nombre,
    required String telefono,
    required String clave,
    required bool autorizacionFirmada,
  }) async {
    final data = await _api.enviar('POST', '/api/admin/cuentas', token: sesion.token, body: {
      'nombre': nombre,
      'telefono': telefono,
      'clave': clave,
      'autorizacionFirmada': autorizacionFirmada,
    }) as Map<String, dynamic>;
    return Usuario(
      id: (data['id'] as num).toInt(),
      nombre: '${data['nombre']}',
      telefono: '${data['telefono']}',
    );
  }

  @override
  Future<void> restablecerClave({
    required Sesion sesion,
    required int idUsuario,
    required String clave,
  }) =>
      _api.enviar('PUT', '/api/admin/cuentas/$idUsuario/clave',
          token: sesion.token, body: {'clave': clave});

  @override
  Future<void> borrarPrecio({required Sesion sesion, required int idPrecio}) =>
      _api.enviar('DELETE', '/api/admin/precios/$idPrecio', token: sesion.token);

  static CuentaResumen _desdeJson(Map<String, dynamic> c) => CuentaResumen(
        usuario: Usuario(
          id: (c['id'] as num).toInt(),
          nombre: '${c['nombre']}',
          telefono: '${c['telefono']}',
        ),
        fechaCreacion: DateTime.tryParse('${c['fechaCreacion']}')?.toLocal() ?? DateTime.now(),
        autorizoDatos: c['autorizoDatos'] == true,
        esAdmin: c['esAdmin'] == true,
        precios: (c['precios'] as num?)?.toInt() ?? 0,
        politicaVersion: c['politicaVersion'] as String?,
      );
}
