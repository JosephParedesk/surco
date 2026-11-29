import 'dart:convert';

import '../domain/gateways/almacen_local.dart';
import '../domain/model/sesion.dart';
import '../domain/model/usuario.dart';

/// Guarda la sesión en el celular para no tener que volver a entrar cada vez que se abre la
/// aplicación.
///
/// Un productor que está en la plaza, con el celular en una mano y el bulto en la otra, no va a
/// escribir su teléfono y su clave cada vez que quiera mirar un precio. El servidor da un token
/// que vale treinta días: aquí se guarda ese token y se vuelve a usar mientras siga vivo.
///
/// Se guarda en el almacenamiento privado de la aplicación, que en Android ninguna otra aplicación
/// puede leer mientras el celular no esté rooteado. No va cifrado: para cifrarlo haría falta el
/// llavero del sistema (otro plugin) y lo que se protege es un token que caduca solo y que no
/// deja cambiar la clave ni ver datos de nadie más.
class SesionLocal {
  const SesionLocal(this._almacen);

  static const _clave = 'sesion';

  final AlmacenLocal? _almacen;

  /// La sesión que quedó guardada, o null si no hay, está dañada o el token ya venció.
  Sesion? leer({required DateTime ahora}) {
    final guardado = _almacen?.leer(_clave);
    if (guardado == null || guardado.isEmpty) return null;
    try {
      final datos = jsonDecode(guardado) as Map<String, Object?>;
      final token = datos['token'] as String;
      final vence = vencimientoDe(token);
      // Si ya venció no se restaura: es mejor pedir la clave al abrir que dejar que el productor
      // escriba un precio y perderlo porque el servidor lo rechaza.
      if (vence != null && !vence.isAfter(ahora)) return null;
      return Sesion(
        token: token,
        usuario: Usuario(
          id: datos['id'] as int,
          nombre: datos['nombre'] as String,
          telefono: datos['telefono'] as String,
        ),
      );
    } on Object {
      // Un formato viejo o un archivo a medio escribir: se empieza sin sesión y ya.
      return null;
    }
  }

  Future<void> guardar(Sesion sesion) async => _almacen?.guardar(
        _clave,
        jsonEncode({
          'token': sesion.token,
          'id': sesion.usuario.id,
          'nombre': sesion.usuario.nombre,
          'telefono': sesion.usuario.telefono,
        }),
      );

  Future<void> borrar() async => _almacen?.guardar(_clave, '');

  /// Cuándo caduca el token, leído del propio token.
  ///
  /// El token es un JWT: tres partes separadas por punto, y la del medio lleva la fecha de
  /// vencimiento en texto. Se lee solo para saber si vale la pena restaurar la sesión; quien
  /// decide de verdad si el token sirve es el servidor, que es el único que puede comprobar la
  /// firma. Devuelve null si el token no tiene esa forma.
  static DateTime? vencimientoDe(String token) {
    final partes = token.split('.');
    if (partes.length != 3) return null;
    try {
      final carga = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(partes[1]))));
      final exp = (carga as Map<String, Object?>)['exp'];
      return exp is int ? DateTime.fromMillisecondsSinceEpoch(exp * 1000) : null;
    } on Object {
      return null;
    }
  }
}
