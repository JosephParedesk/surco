import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/gateways/almacen_local.dart';

/// Guarda los ajustes en el almacenamiento del celular con `shared_preferences`.
///
/// Se abre una sola vez al arrancar la aplicación ([abrir]); de ahí en adelante leer es inmediato,
/// que es lo que necesita la pantalla para pintarse sin esperar al disco.
class AlmacenPreferencias implements AlmacenLocal {
  AlmacenPreferencias(this._preferencias);

  static Future<AlmacenPreferencias> abrir() async =>
      AlmacenPreferencias(await SharedPreferences.getInstance());

  final SharedPreferences _preferencias;

  @override
  String? leer(String clave) => _preferencias.getString(clave);

  @override
  Future<void> guardar(String clave, String valor) => _preferencias.setString(clave, valor);
}
