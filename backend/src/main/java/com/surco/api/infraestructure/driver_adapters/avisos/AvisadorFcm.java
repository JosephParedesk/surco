package com.surco.api.infraestructure.driver_adapters.avisos;

import java.io.FileInputStream;
import java.io.IOException;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.google.auth.oauth2.GoogleCredentials;
import com.google.firebase.FirebaseApp;
import com.google.firebase.FirebaseOptions;
import com.google.firebase.messaging.FirebaseMessaging;
import com.google.firebase.messaging.Message;
import com.google.firebase.messaging.Notification;
import com.surco.api.domain.model.catalogo.gateways.RepositorioCatalogo;
import com.surco.api.domain.model.precio.RegistroPrecio;
import com.surco.api.domain.model.precio.gateways.AvisadorDePrecios;

/**
 * Entrega los avisos de precio por Firebase Cloud Messaging (HU-13).
 *
 * <p>El servidor no puede abrirle una conexión a un celular: con datos móviles no tiene dirección
 * fija y además se duerme. Android mantiene una sola conexión permanente con Google y despierta a
 * la aplicación cuando llega un mensaje por ahí; ese es el único camino. Aquí se le entrega el
 * mensaje a Google y Google lo reparte.
 *
 * <p>Se publica por <em>temas</em>: el celular le dice a Google "sigo el producto 7" y el servidor
 * publica "a quien siga el producto 7". Así el servidor nunca guarda quién sigue qué, que es lo
 * que evita pedir cuenta para recibir avisos y lo que deja fuera un dato personal más (HU-09).
 *
 * <p>Si no hay credenciales configuradas —en desarrollo, en las pruebas, o antes de crear el
 * proyecto de Firebase— la clase se queda callada y la aplicación funciona igual.
 */
@Component
public class AvisadorFcm implements AvisadorDePrecios {

    private static final Logger log = LoggerFactory.getLogger(AvisadorFcm.class);

    private final FirebaseMessaging mensajeria;
    private final RepositorioCatalogo catalogo;

    /**
     * @param rutaCredenciales archivo de la cuenta de servicio de Firebase, por la variable de
     *     entorno FCM_CREDENCIALES; vacío deja los avisos apagados
     * @param catalogo de donde salen los nombres del producto, el mercado y la unidad
     */
    public AvisadorFcm(@Value("${avisos.fcm.credenciales:}") String rutaCredenciales,
            RepositorioCatalogo catalogo) {
        this.catalogo = catalogo;
        this.mensajeria = abrirFirebase(rutaCredenciales);
    }

    @Override
    public void precioNuevo(RegistroPrecio registro) {
        if (mensajeria == null) {
            return;
        }
        try {
            var aviso = AvisoDePrecio.de(registro, catalogo.consultar());
            if (aviso == null) {
                return;
            }
            // Se manda sin esperar la respuesta: el productor que acaba de registrar el precio no
            // tiene por qué quedarse mirando la pantalla mientras Google recibe el mensaje.
            mensajeria.sendAsync(Message.builder()
                .setTopic(aviso.tema())
                .setNotification(Notification.builder()
                    .setTitle(aviso.titulo())
                    .setBody(aviso.cuerpo())
                    .build())
                .putAllData(aviso.datos())
                .build());
        } catch (RuntimeException e) {
            // Que no salga el aviso no puede tumbar el registro del precio.
            log.warn("No se pudo enviar el aviso del precio {}: {}", registro.id(), e.getMessage());
        }
    }

    private static FirebaseMessaging abrirFirebase(String rutaCredenciales) {
        if (rutaCredenciales == null || rutaCredenciales.isBlank()) {
            log.info("Avisos de precio apagados: no hay credenciales de Firebase (FCM_CREDENCIALES).");
            return null;
        }
        try (var credenciales = new FileInputStream(rutaCredenciales)) {
            var opciones = FirebaseOptions.builder()
                .setCredentials(GoogleCredentials.fromStream(credenciales))
                .build();
            var app = FirebaseApp.getApps().isEmpty() ? FirebaseApp.initializeApp(opciones)
                : FirebaseApp.getInstance();
            log.info("Avisos de precio encendidos.");
            return FirebaseMessaging.getInstance(app);
        } catch (IOException | RuntimeException e) {
            // Credenciales mal puestas no deben impedir que arranque la API.
            log.error("No se pudo abrir Firebase con '{}': {}. Los avisos quedan apagados.",
                rutaCredenciales, e.getMessage());
            return null;
        }
    }
}
