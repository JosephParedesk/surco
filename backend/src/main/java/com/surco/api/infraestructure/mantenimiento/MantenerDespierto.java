package com.surco.api.infraestructure.mantenimiento;

import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Clock;
import java.time.Duration;
import java.time.LocalTime;
import java.time.ZoneId;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/**
 * Golpea la propia dirección pública cada pocos minutos para que el alojamiento no duerma el
 * servicio.
 *
 * <p>Los planes gratuitos apagan el servicio cuando pasa un rato sin recibir peticiones, y volver a
 * encenderlo tarda cerca de un minuto. Para una demostración en clase ese minuto es justo el peor
 * momento posible.
 *
 * <p>Tres cosas que conviene tener claras antes de tocar esto:
 *
 * <ul>
 *   <li>Esto <b>sostiene</b> el servicio despierto, no lo <b>resucita</b>: una vez dormido, el
 *       programador de tareas también está dormido y nadie manda el latido. Lo despierta la
 *       primera persona que entre, pagando la espera.
 *   <li>Por eso late solo en una franja del día. Mantenerlo despierto las veinticuatro horas se
 *       gasta prácticamente toda la cuota mensual de horas del plan gratuito.
 *   <li>Apunta a {@code /api/salud}, que no consulta la base de datos, para no mantener despierto
 *       de paso el servidor de datos y gastarle su propia cuota de cómputo.
 * </ul>
 *
 * <p>Con {@code APP_KEEPALIVE_URL} vacía no hace nada, que es como corre en desarrollo.
 */
@Component
class MantenerDespierto {

    private static final Logger LOG = LoggerFactory.getLogger(MantenerDespierto.class);

    private final HttpClient http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(10)).build();

    private final String url;
    private final int desdeHora;
    private final int hastaHora;
    private final ZoneId zona;
    private final Clock reloj;

    MantenerDespierto(
            @Value("${app.keepalive.url:}") String url,
            @Value("${app.keepalive.desde-hora:6}") int desdeHora,
            @Value("${app.keepalive.hasta-hora:22}") int hastaHora,
            @Value("${app.keepalive.zona:America/Bogota}") String zona,
            Clock reloj) {
        this.url = url == null ? "" : url.trim();
        this.desdeHora = desdeHora;
        this.hastaHora = hastaHora;
        this.zona = ZoneId.of(zona);
        this.reloj = reloj;
    }

    @Scheduled(fixedDelayString = "${app.keepalive.cada-ms:600000}",
        initialDelayString = "${app.keepalive.cada-ms:600000}")
    void latido() {
        if (url.isEmpty() || !enHorario()) {
            return;
        }
        try {
            var peticion = HttpRequest.newBuilder(URI.create(url))
                .timeout(Duration.ofSeconds(20))
                .GET()
                .build();
            var respuesta = http.send(peticion, HttpResponse.BodyHandlers.discarding());
            LOG.debug("Latido a {}: {}", url, respuesta.statusCode());
        } catch (IOException | IllegalArgumentException e) {
            // Que el latido falle no es un problema del servicio: se reintenta al siguiente turno.
            LOG.debug("El latido no llegó a {}: {}", url, e.getMessage());
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        }
    }

    /** La franja es media abierta: con 6 y 22 late desde las 6:00 hasta las 21:59. */
    private boolean enHorario() {
        var hora = LocalTime.now(reloj.withZone(zona)).getHour();
        return hora >= desdeHora && hora < hastaHora;
    }
}
