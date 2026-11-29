package com.surco.api.domain.model.usuario;

import java.time.Instant;

/**
 * Constancia de que el productor autorizó el tratamiento de sus datos personales (HU-09).
 *
 * <p>La Ley 1581 de 2012 exige autorización previa, expresa e informada, y exige poder
 * demostrarla. Por eso no basta con mostrar el aviso en la pantalla: se guarda cuándo autorizó
 * y qué versión de la política estaba vigente, que es lo que permite demostrar qué fue lo que
 * aceptó.
 *
 * @param fecha momento en que el productor autorizó, en UTC
 * @param version versión de la política que aceptó, por ejemplo "2026-10"
 */
public record AutorizacionDatos(Instant fecha, String version) {

    /**
     * Versión vigente de la política de tratamiento de datos.
     *
     * <p>Cambiarla cada vez que cambie el documento {@code docs/politica-de-tratamiento-de-datos.md}:
     * así se sabe quién aceptó cuál.
     */
    public static final String VERSION_VIGENTE = "2026-10";
}
