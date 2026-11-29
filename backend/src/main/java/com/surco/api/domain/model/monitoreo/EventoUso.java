
package com.surco.api.domain.model.monitoreo;

import java.time.Instant;

import com.surco.api.domain.model.exception.ReglaNegocioException;

/**
 * Una acción registrada.
 *
 * <p>{@code idUsuario} es nulo cuando quien la hizo no tenía sesión, que es el caso normal: consultar
 * precios no exige cuenta. Lo decide el servidor a partir del token y nunca el cliente.
 *
 * @param detalle texto corto que da contexto según el tipo; por ejemplo, qué filtro se aplicó.
 */
public record EventoUso(Long id, TipoEvento tipo, OrigenEvento origen, String dispositivo, Long idUsuario,
        Long idProducto, Long idMercado, String detalle, Instant fecha) {

    /** Tope del texto de detalle; la columna no acepta más y recortar es mejor que fallar. */
    public static final int LARGO_DETALLE = 60;

    /** Tope del identificador de la instalación; es lo que acepta la columna. */
    public static final int LARGO_DISPOSITIVO = 40;

    public EventoUso {
        if (dispositivo == null || dispositivo.isBlank()) {
            throw new ReglaNegocioException(ReglaNegocioException.Tipo.EVENTO_INVALIDO);
        }
        if (tipo == null || fecha == null) {
            throw new ReglaNegocioException(ReglaNegocioException.Tipo.EVENTO_INVALIDO);
        }
        dispositivo = recortar(dispositivo, LARGO_DISPOSITIVO);
        detalle = detalle == null || detalle.isBlank() ? null : recortar(detalle, LARGO_DETALLE);
        origen = origen == null ? OrigenEvento.APP : origen;
    }

    private static String recortar(String texto, int largo) {
        var limpio = texto.trim();
        return limpio.length() <= largo ? limpio : limpio.substring(0, largo);
    }
}
