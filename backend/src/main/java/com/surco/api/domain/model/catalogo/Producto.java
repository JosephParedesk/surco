package com.surco.api.domain.model.catalogo;

/**
 * Producto agropecuario del catálogo.
 *
 * @param id identificador; null mientras no se ha guardado
 * @param nombre nombre tal como se muestra ("Tomate de árbol")
 * @param nombreNormalizado nombre comparable, sin tildes y en singular ("tomate de arbol")
 * @param emoji ícono que se muestra en la app
 * @param idCategoria categoría a la que pertenece
 * @param idUnidadDefecto unidad en que suele venderse
 * @param creadoPor productor que lo agregó; null si viene del catálogo inicial
 */
public record Producto(Long id, String nombre, String nombreNormalizado, String emoji, Long idCategoria,
        Long idUnidadDefecto, Long creadoPor) {
}
