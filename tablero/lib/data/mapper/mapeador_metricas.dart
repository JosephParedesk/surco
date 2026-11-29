import '../../domain/model/metricas.dart';

/// Traduce la respuesta del panel de monitoreo.
class MapeadorMetricas {
  const MapeadorMetricas._();

  static Metricas desdeJson(Object? data) {
    if (data is! Map<String, dynamic>) return Metricas.vacias;
    return Metricas(
      eventos: _entero(data['eventos']),
      dispositivos: _entero(data['dispositivos']),
      conCuenta: _entero(data['conCuenta']),
      porTipo: _conteos(data['porTipo']),
      productosConsultados: _conteos(data['productosConsultados']),
      productosCompartidos: _conteos(data['productosCompartidos']),
      filtrosUsados: _conteos(data['filtrosUsados']),
      porDia: _conteos(data['porDia']),
      calificaciones: _lista(data['calificaciones'])
          .map((p) => Puntaje(
                funcionalidad: '${p['funcionalidad']}',
                promedio: (p['promedio'] as num?)?.toDouble() ?? 0,
                votos: _entero(p['votos']),
              ))
          .toList(),
      comentarios: _lista(data['comentarios'])
          .map((c) => Opinion(
                funcionalidad: '${c['funcionalidad']}',
                estrellas: _entero(c['estrellas']),
                comentario: '${c['comentario']}',
                fecha: DateTime.tryParse('${c['fecha']}')?.toLocal() ?? DateTime.now(),
              ))
          .toList(),
    );
  }

  static List<Conteo> _conteos(Object? valor) => _lista(valor)
      .map((c) => Conteo(etiqueta: '${c['etiqueta']}', veces: _entero(c['veces'])))
      .toList();

  static List<Map<String, dynamic>> _lista(Object? valor) =>
      valor is List ? valor.whereType<Map<String, dynamic>>().toList() : const [];

  static int _entero(Object? valor) => valor is num ? valor.toInt() : 0;
}
