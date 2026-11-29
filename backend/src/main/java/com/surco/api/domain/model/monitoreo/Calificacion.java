
package com.surco.api.domain.model.monitoreo;

import java.time.Instant;

import com.surco.api.domain.model.exception.ReglaNegocioException;

/**
 * Lo que una persona opinó de una funcionalidad: de una a cinco estrellas y, si quiso, un
 * comentario.
 *
 * <p>El comentario es opcional a propósito. Pedirlo obligatorio hace que la gente invente algo
 * para poder cerrar la ventana, y ese texto no sirve para nada.
 */
public record Calificacion(Long id, String funcionalidad, int estrellas, String comentario, String dispositivo,
        Long idUsuario, Instant fecha) {

    public static final int MINIMO = 1;
    public static final int MAXIMO = 5;
    public static final int LARGO_COMENTARIO = 500;

    /** Tope del nombre de la funcionalidad; es lo que acepta la columna. */
    public static final int LARGO_FUNCIONALIDAD = 30;

    public Calificacion {
        if (estrellas < MINIMO || estrellas > MAXIMO) {
            throw new ReglaNegocioException(ReglaNegocioException.Tipo.CALIFICACION_INVALIDA);
        }
        if (funcionalidad == null || funcionalidad.isBlank() || dispositivo == null || dispositivo.isBlank()) {
            throw new ReglaNegocioException(ReglaNegocioException.Tipo.CALIFICACION_INVALIDA);
        }
        funcionalidad = funcionalidad.trim();
        if (funcionalidad.length() > LARGO_FUNCIONALIDAD) {
            funcionalidad = funcionalidad.substring(0, LARGO_FUNCIONALIDAD);
        }
        dispositivo = dispositivo.trim();
        if (comentario == null || comentario.isBlank()) {
            comentario = null;
        } else {
            comentario = comentario.trim();
            if (comentario.length() > LARGO_COMENTARIO) {
                comentario = comentario.substring(0, LARGO_COMENTARIO);
            }
        }
    }
}
