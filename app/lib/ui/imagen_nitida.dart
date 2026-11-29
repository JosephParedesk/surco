import 'package:flutter/material.dart';

/// Un PNG dibujado al tamaño que de verdad va a ocupar en la pantalla.
///
/// Los dibujos de los productos vienen a 256 píxeles y el logo a 1254, pero en pantalla se ven a
/// 20, a 30 o a 40. Si se decodifican a su tamaño original, quien tiene que encogerlos es la
/// tarjeta gráfica, cada vez que pinta, y el resultado se ve sucio: los contornos finos de los
/// dibujos se parten y el logo queda emborronado.
///
/// `cacheWidth` le dice al decodificador que deje la imagen del tamaño justo desde el principio,
/// que es donde el encogido se puede hacer bien. Se multiplica por los puntos por pulgada de la
/// pantalla para que en un monitor de alta resolución —o en un celular, donde son dos o tres por
/// punto— no salga al revés, pequeña y borrosa.
///
/// De paso gasta mucha menos memoria: un icono de 256 ocupa 256 KB en memoria aunque se vea de
/// 20 píxeles, y en la lista de precios hay decenas a la vez.
class ImagenNitida extends StatelessWidget {
  const ImagenNitida(this.ruta, {super.key, required this.lado});

  final String ruta;

  /// Lo que mide el lado en pantalla. Las imágenes del proyecto son cuadradas.
  final double lado;

  @override
  Widget build(BuildContext context) {
    // Solo se pasa el ancho: el alto lo saca del mismo archivo y no hay cómo deformarlo.
    return Image.asset(
      ruta,
      width: lado,
      height: lado,
      cacheWidth: (lado * MediaQuery.devicePixelRatioOf(context)).round(),
    );
  }
}
