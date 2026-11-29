import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../domain/gateways/avisos_de_precio.dart';

/// Suscribe el celular a los avisos de los productos que sigue, con Firebase Cloud Messaging.
///
/// Es el único camino para que una notificación llegue con la pantalla apagada: Android mantiene
/// una sola conexión permanente con Google y despierta a la aplicación cuando entra un mensaje
/// por ahí. Una aplicación no puede dejar su propia conexión abierta; el sistema la corta a los
/// minutos para ahorrar batería.
///
/// La suscripción pasa entre el celular y Google: el servidor de Surco no se entera de
/// qué sigue cada quien.
class AvisosFirebase implements AvisosDePrecio {
  AvisosFirebase._(this._mensajeria);

  final FirebaseMessaging _mensajeria;

  /// Prende los avisos, o devuelve null si no se puede.
  ///
  /// Pasa cuando falta el `google-services.json`, cuando el celular no tiene los servicios de
  /// Google, o cuando no hay internet al arrancar. La aplicación tiene que funcionar igual: los
  /// avisos son un extra, no el producto.
  static Future<AvisosFirebase?> prender() async {
    try {
      await Firebase.initializeApp();
      return AvisosFirebase._(FirebaseMessaging.instance);
    } on Object catch (e) {
      debugPrint('Avisos de precio apagados: $e');
      return null;
    }
  }

  @override
  Future<bool> pedirPermiso() async {
    try {
      final respuesta = await _mensajeria.requestPermission();
      return respuesta.authorizationStatus == AuthorizationStatus.authorized ||
          respuesta.authorizationStatus == AuthorizationStatus.provisional;
    } on Object catch (e) {
      debugPrint('No se pudo pedir el permiso de notificaciones: $e');
      return false;
    }
  }

  @override
  Future<void> seguir(int productoId) => _intentar(
        () => _mensajeria.subscribeToTopic(AvisosDePrecio.temaDe(productoId)),
      );

  @override
  Future<void> dejarDeSeguir(int productoId) => _intentar(
        () => _mensajeria.unsubscribeFromTopic(AvisosDePrecio.temaDe(productoId)),
      );

  /// Sin internet la suscripción falla. No se reintenta aquí: la aplicación vuelve a suscribir
  /// todos los favoritos cada vez que arranca, así que se arregla sola en la siguiente apertura.
  Future<void> _intentar(Future<void> Function() accion) async {
    try {
      await accion();
    } on Object catch (e) {
      debugPrint('No se pudo cambiar la suscripción a los avisos: $e');
    }
  }
}
