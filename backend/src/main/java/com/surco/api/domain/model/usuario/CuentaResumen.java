package com.surco.api.domain.model.usuario;

import java.time.Instant;

/**
 * Una cuenta vista desde el panel de administración.
 *
 * <p>Incluye la constancia de la autorización de datos porque esta lista es, en la práctica, el
 * registro con el que se demuestra el cumplimiento de la Ley 1581: quién autorizó, cuándo y qué
 * versión de la política aceptó.
 *
 * @param precios cuántos precios ha reportado; sirve para saber quién está participando de verdad
 */
public record CuentaResumen(Usuario usuario, Instant fechaCreacion, boolean autorizoDatos,
        String politicaVersion, boolean esAdmin, long precios) {
}
