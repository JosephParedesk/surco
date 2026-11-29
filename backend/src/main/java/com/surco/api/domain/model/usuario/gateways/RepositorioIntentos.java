package com.surco.api.domain.model.usuario.gateways;

import com.surco.api.domain.model.usuario.IntentosFallidos;

/**
 * Dónde se guardan los intentos fallidos de inicio de sesión de cada celular.
 *
 * <p>La regla de cuántos intentos se permiten y por cuánto tiempo vive en
 * {@link IntentosFallidos}, en el dominio. Esta interfaz solo dice dónde se anotan.
 */
public interface RepositorioIntentos {

    /**
     * @param telefono celular que intenta entrar
     * @return lo que lleva ese celular, o {@link IntentosFallidos#NINGUNO} si está limpio
     */
    IntentosFallidos de(String telefono);

    void guardar(String telefono, IntentosFallidos intentos);

    /** Se llama cuando el productor por fin entra: el contador vuelve a cero. */
    void limpiar(String telefono);
}
