package com.surco.api.infraestructure.entry_points;

import org.springframework.security.oauth2.jwt.Jwt;

import com.surco.api.domain.model.usuario.Usuario;

/**
 * Quién hizo la petición, leído del token firmado.
 *
 * <p>El autor sale siempre de aquí y nunca del cuerpo ni de la ruta de la petición: el cliente no puede
 * decir que es otra persona.
 */
public final class AutorDelToken {

    private AutorDelToken() {
    }

    /**
     * @param jwt token de la sesión; null cuando la ruta es pública y no vino token
     * @return el usuario del token, o null si no hay sesión
     */
    public static Usuario de(Jwt jwt) {
        return jwt == null ? null : new Usuario(idDe(jwt), jwt.getClaimAsString("nombre"), null);
    }

    /**
     * @param jwt token de la sesión; null cuando la ruta es pública y no vino token
     * @return el id del usuario, o null si no hay sesión, que es lo normal al consultar precios
     */
    public static Long idDe(Jwt jwt) {
        return jwt == null ? null : Long.valueOf(jwt.getSubject());
    }
}
