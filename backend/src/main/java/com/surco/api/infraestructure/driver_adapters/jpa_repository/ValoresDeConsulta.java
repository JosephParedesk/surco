package com.surco.api.infraestructure.driver_adapters.jpa_repository;

import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;

/**
 * Lee los valores de las filas que devuelven las consultas nativas (Object[]).
 *
 * <p>PostgreSQL, que es la base de producción, y H2, que es la de las pruebas, no devuelven los mismos
 * tipos: un COUNT llega como Long en una y como Integer o BigInteger en la otra, y una fecha como Instant,
 * Timestamp o LocalDateTime. Pasar por aquí evita un ClassCastException que solo aparecería contra una de
 * las dos.
 */
public final class ValoresDeConsulta {

    private ValoresDeConsulta() {
    }

    /** El número, o null si la columna venía vacía. */
    public static Long numero(Object valor) {
        return valor == null ? null : ((Number) valor).longValue();
    }

    /** Un conteo: si la columna venía vacía es que no hubo nada que contar. */
    public static long conteo(Object valor) {
        return valor == null ? 0L : ((Number) valor).longValue();
    }

    /** El texto, o null si la columna venía vacía. */
    public static String texto(Object valor) {
        return valor == null ? null : String.valueOf(valor);
    }

    /** El texto, o cadena vacía si la columna venía vacía; para etiquetas que siempre se muestran. */
    public static String textoOVacio(Object valor) {
        return valor == null ? "" : String.valueOf(valor);
    }

    /**
     * La fecha, en UTC. Todo se guarda en UTC (hibernate.jdbc.time_zone), así que una fecha sin zona se
     * interpreta en UTC.
     */
    public static Instant momento(Object valor) {
        return switch (valor) {
            case null -> null;
            case Instant instante -> instante;
            case Timestamp marca -> marca.toInstant();
            case OffsetDateTime fecha -> fecha.toInstant();
            case LocalDateTime fecha -> fecha.toInstant(ZoneOffset.UTC);
            default -> null;
        };
    }
}
