import 'package:flutter_test/flutter_test.dart';
import 'package:surco/domain/gateways/avisos_de_precio.dart';
import 'package:surco/estado/preferencias.dart';

import 'falsos.dart';

/// HU-13: cuando alguien reporta un precio de un producto que el productor sigue, le llega un
/// aviso a la barra de notificaciones aunque tenga la aplicación cerrada.
///
/// El celular se suscribe a un "tema" por producto; el servidor publica en ese tema sin saber
/// quién está suscrito. Por eso esto no necesita cuenta y los favoritos no salen del celular.
void main() {
  test('el nombre del tema es el mismo que arma el servidor', () {
    // Si esto cambia, hay que cambiar también AvisoDePrecio.temaDe en el backend.
    expect(AvisosDePrecio.temaDe(7), 'producto-7');
  });

  test('seguir un producto suscribe el celular, y dejarlo lo desuscribe', () async {
    final avisos = AvisosFalsos();
    final preferencias = Preferencias(almacen: AlmacenEnMemoria(), avisos: avisos);

    await preferencias.alternarFavorito(7, precioActual: 42000);
    expect(avisos.seguidos, ['producto-7']);
    expect(avisos.permisosPedidos, 1, reason: 'el permiso se pide al seguir el primero');

    await preferencias.alternarFavorito(7);
    expect(avisos.dejados, ['producto-7']);
  });

  test('al arrancar se vuelven a suscribir los productos ya seguidos', () async {
    // Como si la aplicación se acabara de abrir: los favoritos estaban guardados de antes.
    final avisos = AvisosFalsos();
    final preferencias = Preferencias(
      almacen: AlmacenEnMemoria({'favoritos': '1,7,15'}),
      avisos: avisos,
    );

    await preferencias.sincronizarAvisos();

    expect(avisos.seguidos, ['producto-1', 'producto-7', 'producto-15']);
  });

  test('sin avisos configurados los favoritos siguen funcionando igual', () async {
    // Es lo que pasa cuando falta el google-services.json o el celular no tiene Google.
    final preferencias = Preferencias(almacen: AlmacenEnMemoria());

    await preferencias.alternarFavorito(7, precioActual: 42000);
    await preferencias.sincronizarAvisos();

    expect(preferencias.esFavorito(7), isTrue);
  });
}
