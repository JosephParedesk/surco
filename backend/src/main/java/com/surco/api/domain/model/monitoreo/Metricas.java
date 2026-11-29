
package com.surco.api.domain.model.monitoreo;

import java.time.Instant;
import java.util.List;

/**
 * Lo que muestra el panel de monitoreo, ya resumido.
 *
 * <p>El resumen se arma en la base de datos y no en memoria: traer todos los eventos al servidor
 * para contarlos aquí funcionaría hoy, con pocos datos, y dejaría de funcionar justo cuando el
 * piloto empiece a tener uso de verdad.
 *
 * @param eventos cuántas acciones se registraron en el rango
 * @param dispositivos cuántas instalaciones distintas las hicieron
 * @param conCuenta cuántas acciones venían de alguien con sesión iniciada
 */
public record Metricas(long eventos, long dispositivos, long conCuenta, List<Conteo> porTipo,
        List<Conteo> productosConsultados, List<Conteo> productosCompartidos, List<Conteo> filtrosUsados,
        List<Conteo> porDia, List<Puntaje> calificaciones, List<Opinion> comentarios) {

    /** Cuántas veces aparece algo. */
    public record Conteo(String etiqueta, long veces) {
    }

    /** Promedio de estrellas de una funcionalidad. */
    public record Puntaje(String funcionalidad, double promedio, long votos) {
    }

    /** Un comentario escrito por alguien, con la nota que puso. */
    public record Opinion(String funcionalidad, int estrellas, String comentario, Instant fecha) {
    }

    public static final Metricas VACIAS = new Metricas(0, 0, 0, List.of(), List.of(), List.of(), List.of(),
        List.of(), List.of(), List.of());
}
