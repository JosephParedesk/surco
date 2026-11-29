
package com.surco.api.domain.model.monitoreo.gateways;

import java.time.Instant;
import java.util.List;

import com.surco.api.domain.model.monitoreo.Calificacion;
import com.surco.api.domain.model.monitoreo.EventoUso;
import com.surco.api.domain.model.monitoreo.Metricas;

/** Donde quedan los eventos y las calificaciones, y de dónde sale el resumen del panel. */
public interface RepositorioMonitoreo {

    void guardarEventos(List<EventoUso> eventos);

    Calificacion guardarCalificacion(Calificacion calificacion);

    /**
     * El resumen del panel entre dos momentos.
     *
     * @param tope cuántas filas devolver en las listas de más consultado, más compartido y
     *     comentarios; las listas vienen ordenadas de mayor a menor
     */
    Metricas metricas(Instant desde, Instant hasta, int tope);
}
