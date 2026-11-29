package com.surco.api.domain.model.precio.gateways;

import com.surco.api.domain.model.precio.RegistroPrecio;

/**
 * Avisa a quien sigue un producto que acaban de reportarle un precio nuevo (HU-13).
 *
 * <p>El dominio solo declara que el aviso tiene que salir; quién lo entrega —hoy, las
 * notificaciones de Android— es cosa de la infraestructura.
 */
public interface AvisadorDePrecios {

    /**
     * Manda el aviso del precio recién guardado.
     *
     * <p>Nunca lanza excepciones: que falle el aviso no puede tumbar el registro del precio, que es
     * lo que de verdad le importa al productor que está en la plaza.
     *
     * @param registro el precio tal como quedó guardado, ya con su id
     */
    void precioNuevo(RegistroPrecio registro);
}
