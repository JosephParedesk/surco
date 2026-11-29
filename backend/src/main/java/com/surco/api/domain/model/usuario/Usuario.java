package com.surco.api.domain.model.usuario;

/**
 * Productor que consulta y registra precios.
 *
 * @param id identificador en la base de datos; null mientras no se ha guardado
 * @param nombre nombre que se muestra junto a los precios que reporta
 * @param telefono celular de 10 dígitos con el que inicia sesión
 */
public record Usuario(Long id, String nombre, String telefono) {
}
