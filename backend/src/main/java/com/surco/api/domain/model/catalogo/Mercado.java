package com.surco.api.domain.model.catalogo;

/**
 * Plaza o punto de venta de Valle Alto.
 *
 * @param id identificador
 * @param nombre nombre del mercado
 * @param direccion dirección; puede ser null
 */
public record Mercado(Long id, String nombre, String direccion) {
}
