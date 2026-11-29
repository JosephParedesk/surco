import 'dart:math';

import '../../domain/gateways/almacen_local.dart';

/// El identificador de la instalación, para poder contar cuántos teléfonos distintos usan la
/// aplicación sin saber de quién es cada uno.
///
/// Se inventa al azar la primera vez y se guarda en el celular. No sale de ningún dato de la
/// persona ni del aparato: no es el número de celular, ni el IMEI, ni la cuenta de Google. Si
/// alguien borra los datos de la aplicación, nace otro y la instalación empieza a contarse como
/// nueva, que es exactamente lo que se quiere.
class IdentidadDispositivo {
  const IdentidadDispositivo._();

  static const clave = 'dispositivo';

  /// Lee el identificador guardado, o crea uno y lo guarda.
  ///
  /// Sin almacenamiento (pruebas) devuelve uno nuevo cada vez, que no estorba porque en ese caso
  /// tampoco se manda nada.
  static String de(AlmacenLocal? almacen) {
    final guardado = almacen?.leer(clave);
    if (guardado != null && guardado.length >= 8) return guardado;
    final nuevo = _inventar();
    almacen?.guardar(clave, nuevo);
    return nuevo;
  }

  static String _inventar() {
    final azar = Random.secure();
    return List.generate(16, (_) => azar.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }
}
