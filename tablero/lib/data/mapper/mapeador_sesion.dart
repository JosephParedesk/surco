import '../../domain/model/sesion.dart';
import '../../domain/model/usuario.dart';

class MapeadorSesion {
  const MapeadorSesion._();

  static Sesion desdeJson(Object? item) {
    final json = item as Map<String, dynamic>;
    final usuario = json['usuario'] as Map<String, dynamic>;
    return Sesion(
      token: json['token'] as String,
      usuario: Usuario(
        id: usuario['id'] as int,
        nombre: usuario['nombre'] as String,
        telefono: usuario['telefono'] as String,
      ),
    );
  }
}
