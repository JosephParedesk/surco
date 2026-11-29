package com.surco.api.domain.model.usuario;

import java.time.Duration;
import java.time.Instant;

/**
 * Intentos fallidos de inicio de sesión de un celular dentro de una ventana de tiempo.
 *
 * <p>Sin esto, cualquiera con el número de celular de un productor puede probar contraseñas sin
 * descanso hasta acertar. Con cinco intentos permitidos cada quince minutos, probar un diccionario
 * de claves pasa de tomar minutos a tomar años, y al productor que de verdad olvidó su clave la
 * espera no lo deja por fuera más que un rato.
 *
 * <p>El contador se cuenta por celular y no por dirección de internet: a un atacante le basta
 * cambiar de red para estrenar contador, pero lo que se está protegiendo es la cuenta, y la cuenta
 * queda igual de protegida venga de donde venga el intento.
 *
 * @param fallos cuántos intentos fallidos van en la ventana
 * @param desde cuándo empezó a contarse la ventana; null si no hay ningún fallo
 */
public record IntentosFallidos(int fallos, Instant desde) {

    /** Intentos permitidos antes de bloquear. */
    public static final int MAXIMO = 5;

    /** Cuánto dura la ventana, y cuánto dura el bloqueo cuando se llena. */
    public static final Duration VENTANA = Duration.ofMinutes(15);

    public static final IntentosFallidos NINGUNO = new IntentosFallidos(0, null);

    /**
     * Suma un intento fallido. Si el anterior ya quedó fuera de la ventana, el conteo vuelve a
     * empezar: lo que se castiga es insistir seguido, no equivocarse de vez en cuando.
     *
     * @param ahora momento del intento
     * @return el conteo actualizado
     */
    public IntentosFallidos conFalloEn(Instant ahora) {
        return dentroDeLaVentana(ahora) ? new IntentosFallidos(fallos + 1, desde) : new IntentosFallidos(1, ahora);
    }

    /**
     * @param ahora momento de la consulta
     * @return true si ese celular llegó al máximo y todavía está dentro de la ventana
     */
    public boolean bloqueadoEn(Instant ahora) {
        return fallos >= MAXIMO && dentroDeLaVentana(ahora);
    }

    private boolean dentroDeLaVentana(Instant ahora) {
        return desde != null && Duration.between(desde, ahora).compareTo(VENTANA) < 0;
    }
}
