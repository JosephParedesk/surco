import 'package:share_plus/share_plus.dart';

import '../domain/model/registro_precio.dart';
import 'formatos.dart';

/// El mensaje que se manda al grupo de WhatsApp de la vereda con un precio.
///
/// En el campo la información circula por WhatsApp, no por aplicaciones, así que el precio tiene
/// que poder salir de la app en un texto que se entienda solo: producto, cuánto, por qué unidad,
/// en qué mercado, cuándo, si subió o bajó y quién lo reportó.
String mensajeDePrecio(RegistroPrecio registro, {required DateTime ahora}) => [
      '${registro.producto.emoji} ${registro.producto.nombre}: '
          '${formatearPrecio(registro.precio)} por ${registro.unidad.singular}',
      '${registro.mercado.nombre} · ${formatearCuando(registro.fecha, ahora)}',
      _comoVa(registro.tendencia),
      'Reportado por ${registro.reportadoPor}',
      '',
      'Precio tomado de Surco, los precios del campo reportados por la comunidad.',
    ].join('\n');

String _comoVa(Tendencia tendencia) => switch (tendencia) {
      Tendencia.subio => 'Subió frente al precio anterior',
      Tendencia.igual => 'Igual que el precio anterior',
      Tendencia.bajo => 'Bajó frente al precio anterior',
    };

/// Abre el menú de compartir del celular: WhatsApp, mensajes o lo que el productor tenga puesto.
///
/// No se abre WhatsApp directamente a propósito: así funciona igual para quien comparte por
/// mensaje de texto o por Telegram, y no hay que pedir permisos de otra aplicación.
Future<void> compartirTexto(String texto) => SharePlus.instance.share(ShareParams(text: texto));
