package com.surco.api.domain.model.precio;

/**
 * Precio junto al nombre de quien lo reportó, tal como se muestra en la app.
 *
 * @param registro el precio guardado
 * @param reportadoPor nombre del productor que lo registró
 */
public record PrecioReportado(RegistroPrecio registro, String reportadoPor) {
}
