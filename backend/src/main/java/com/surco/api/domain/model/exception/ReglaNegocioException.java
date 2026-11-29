package com.surco.api.domain.model.exception;

/** Regla de negocio incumplida. La infraestructura decide cómo mostrarla (código HTTP). */
public class ReglaNegocioException extends RuntimeException {

    public enum Tipo {
        CELULAR_REGISTRADO("Ya existe una cuenta con ese celular."),
        CREDENCIALES_INVALIDAS("Número o contraseña incorrectos."),
        NOMBRE_PRODUCTO_INVALIDO("Escriba el nombre del producto, con al menos 3 letras."),
        PRECIO_NO_EXISTE("Ese precio ya no existe."),
        PRECIO_DE_OTRA_PERSONA("Solo puede corregir o borrar los precios que usted reportó."),
        DEMASIADOS_INTENTOS("Demasiados intentos. Espere quince minutos y vuelva a intentar."),
        AUTORIZACION_REQUERIDA("Debe autorizar el tratamiento de sus datos para crear la cuenta."),
        EVENTO_INVALIDO("Evento de uso incompleto."),
        CALIFICACION_INVALIDA("La calificación debe ser de 1 a 5 estrellas."),
        SOLO_ADMINISTRADORES("Esta sección es solo para administradores."),
        REGISTRO_CERRADO("Las cuentas las crea el equipo del proyecto. Pida la suya en el taller."),
        CUENTA_NO_EXISTE("Esa cuenta ya no existe."),
        PRECIO_MUY_VIEJO("Ese precio es de hace más de una semana y ya no se puede registrar.");

        private final String mensaje;

        Tipo(String mensaje) {
            this.mensaje = mensaje;
        }
    }

    private final Tipo tipo;

    public ReglaNegocioException(Tipo tipo) {
        super(tipo.mensaje);
        this.tipo = tipo;
    }

    public Tipo getTipo() {
        return tipo;
    }
}
