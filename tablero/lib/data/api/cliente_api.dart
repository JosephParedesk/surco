import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../domain/model/error_app.dart';

/// URL del backend. En un celular real: flutter run --dart-define=API_URL=http://IP-DEL-COMPUTADOR:8081
String urlApiPorDefecto() {
  const fromEnv = String.fromEnvironment('API_URL');
  if (fromEnv.isNotEmpty) return fromEnv;
  // El emulador de Android llega al computador por 10.0.2.2.
  return !kIsWeb && defaultTargetPlatform == TargetPlatform.android ? 'http://10.0.2.2:8081' : 'http://localhost:8081';
}

/// Único punto que habla HTTP con la API: arma la petición y traduce los errores a ErrorApp.
class ClienteApi {
  /// [resolverUrl] se consulta en **cada** petición: así, si el equipo cambia la dirección del
  /// servidor desde la app, la siguiente consulta ya sale para allá sin reiniciar nada.
  ClienteApi({http.Client? client, String? urlApi, String Function()? resolverUrl})
      : _client = client ?? http.Client(),
        _resolverUrl = resolverUrl ?? (() => urlApi ?? urlApiPorDefecto());

  final http.Client _client;
  final String Function() _resolverUrl;

  Future<Object?> enviar(String method, String path, {Map<String, Object?>? body, String? token}) async {
    final request = http.Request(method, Uri.parse('${_resolverUrl()}$path'));
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    if (token != null) request.headers['Authorization'] = 'Bearer $token';

    final http.Response response;
    final Object? json;
    try {
      response = await http.Response.fromStream(await _client.send(request).timeout(const Duration(seconds: 15)));
      // Spring no envía charset: se decodifica como UTF-8 para no dañar tildes ni emojis.
      json = response.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(response.bodyBytes));
    } on Exception {
      throw const SinConexionException();
    }

    if (response.statusCode == 401 && token != null) throw const SesionVencidaException();
    if (response.statusCode >= 400) {
      final mensaje = json is Map<String, dynamic> ? json['mensaje'] as String? : null;
      final texto = mensaje ?? 'Ocurrió un error (${response.statusCode}). Intente de nuevo.';
      if (response.statusCode == 403) throw SinPermisoException(texto);
      // El servidor se está despertando o se cayó: no es culpa de lo que se mandó.
      if (response.statusCode >= 500) throw SinConexionException(texto);
      throw ErrorApp(texto);
    }
    return json;
  }
}
