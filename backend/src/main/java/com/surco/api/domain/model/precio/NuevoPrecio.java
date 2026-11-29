package com.surco.api.domain.model.precio;

import java.time.Instant;

/**
 * Datos que envía el productor al registrar un precio.
 *
 * @param idProducto producto vendido
 * @param idMercado mercado donde se vendió
 * @param idUnidad unidad de venta
 * @param precio valor en pesos por unidad, mayor que cero
 * @param tendencia tendencia marcada por el productor; si es null, el sistema la calcula
 * @param claveEnvio clave que el celular le puso al precio al guardarlo sin señal (HU-12); con ella un
 *     reenvío no lo duplica. Null si se registró con conexión
 * @param vendidoEn cuándo lo guardó el productor sin señal; null si se registró con conexión
 */
public record NuevoPrecio(Long idProducto, Long idMercado, Long idUnidad, int precio, Tendencia tendencia,
        String claveEnvio, Instant vendidoEn) {

    /** Un precio registrado con conexión: sin clave de envío y con la hora del servidor. */
    public NuevoPrecio(Long idProducto, Long idMercado, Long idUnidad, int precio, Tendencia tendencia) {
        this(idProducto, idMercado, idUnidad, precio, tendencia, null, null);
    }
}
