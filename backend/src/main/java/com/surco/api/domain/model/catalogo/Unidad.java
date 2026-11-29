package com.surco.api.domain.model.catalogo;

/**
 * Medida en que se vende un producto.
 *
 * @param id identificador
 * @param nombreSingular kilo, libra, canastilla, bulto, arroba
 * @param nombrePlural kilos, libras, canastillas, bultos, arrobas
 */
public record Unidad(Long id, String nombreSingular, String nombrePlural) {
}
