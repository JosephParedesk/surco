package com.surco.api.domain.model.catalogo;

/**
 * Agrupación de productos para filtrarlos en la app.
 *
 * @param id identificador
 * @param nombre nombre visible (Tubérculos, Frutas, ...)
 * @param emoji ícono de la categoría; se usa como emoji de respaldo de sus productos
 */
public record Categoria(Long id, String nombre, String emoji) {
}
