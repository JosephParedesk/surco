package com.surco.api.domain.usecase.monitoreo;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.List;

import com.surco.api.domain.model.monitoreo.EventoUso;
import com.surco.api.domain.model.monitoreo.gateways.RepositorioMonitoreo;

/**
 * Guarda las acciones que el cliente fue acumulando.
 *
 * <p>Llegan por lotes y no de una en una: en el campo la conexión es cara y mandar una petición por
 * cada toque gastaría datos del productor para nada.
 */
public class CasoUsoRegistrarEventos {

    /**
     * Cuántos eventos se aceptan en una petición.
     *
     * <p>El endpoint es público, porque consultar precios no exige cuenta, así que necesita un tope:
     * sin él, una sola llamada podría llenar la tabla.
     */
    public static final int MAXIMO_POR_LOTE = 50;

    /**
     * Qué tan vieja puede venir la fecha de un evento.
     *
     * <p>La pone el teléfono, y un teléfono con la hora mal puesta mandaría eventos de 1970 o de
     * 2030 que torcerían la gráfica por día. Fuera de la ventana se usa la hora del servidor: se
     * pierde la hora exacta, pero el conteo sigue sirviendo.
     */
    public static final Duration VENTANA = Duration.ofDays(7);

    private final RepositorioMonitoreo monitoreo;
    private final Clock reloj;

    public CasoUsoRegistrarEventos(RepositorioMonitoreo monitoreo, Clock reloj) {
        this.monitoreo = monitoreo;
        this.reloj = reloj;
    }

    /**
     * @param eventos ya validados, con el autor que decidió el servidor; lo que pase del tope se
     *     descarta en silencio, porque perder una estadística no es motivo para devolverle un error
     *     a quien solo estaba consultando precios
     */
    public void ejecutar(List<EventoUso> eventos) {
        if (eventos.isEmpty()) {
            return;
        }
        var ahora = reloj.instant();
        var limpios = eventos.stream()
            .limit(MAXIMO_POR_LOTE)
            .map(evento -> creible(evento.fecha(), ahora) ? evento : conFecha(evento, ahora))
            .toList();
        monitoreo.guardarEventos(limpios);
    }

    private static boolean creible(Instant fecha, Instant ahora) {
        return !fecha.isAfter(ahora) && fecha.isAfter(ahora.minus(VENTANA));
    }

    private static EventoUso conFecha(EventoUso evento, Instant fecha) {
        return new EventoUso(evento.id(), evento.tipo(), evento.origen(), evento.dispositivo(), evento.idUsuario(),
            evento.idProducto(), evento.idMercado(), evento.detalle(), fecha);
    }
}
