package com.surco.api.domain.model.usuario;

/**
 * Resultado de iniciar sesión o crear una cuenta.
 *
 * @param token token que la API exige para registrar precios
 * @param usuario productor autenticado
 */
public record Sesion(String token, Usuario usuario) {
}
