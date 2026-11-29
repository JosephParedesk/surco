package com.surco.api.domain.model.usuario;

import java.time.Instant;

/**
 * Credenciales del productor, separadas del perfil (relación 1 a 1 con Usuario).
 *
 * @param usuario productor dueño de la cuenta
 * @param claveHash contraseña cifrada; nunca se guarda en texto plano
 * @param fechaCreacion momento en que se creó la cuenta
 */
public record CuentaAcceso(Usuario usuario, String claveHash, Instant fechaCreacion) {

    /** Largo mínimo de una contraseña. */
    public static final int CLAVE_MINIMO = 6;

    /** BCrypt solo tiene en cuenta los primeros 72 bytes: lo que pase de ahí se ignoraría sin avisar. */
    public static final int CLAVE_MAXIMO = 72;

    public static final String MENSAJE_LARGO_CLAVE = "La contraseña debe tener entre 6 y 72 caracteres.";
}
