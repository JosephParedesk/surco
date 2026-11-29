package com.surco.api.domain.model.precio;

public enum Tendencia {
    SUBE, BAJA, IGUAL;

    /**
     * Compara el precio nuevo con el anterior del mismo producto, mercado y unidad.
     *
     * @param precio precio que se está registrando
     * @param anterior último precio registrado, o {@code null} si es el primero
     * @return {@link #SUBE}, {@link #BAJA} o {@link #IGUAL}; sin precio anterior siempre {@link #IGUAL}
     */
    public static Tendencia calcular(int precio, Integer anterior) {
        if (anterior == null || anterior == precio) {
            return IGUAL;
        }
        return precio > anterior ? SUBE : BAJA;
    }
}
