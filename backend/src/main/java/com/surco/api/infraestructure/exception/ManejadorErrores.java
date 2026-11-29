package com.surco.api.infraestructure.exception;

import java.util.Map;

import jakarta.validation.ConstraintViolation;
import jakarta.validation.ConstraintViolationException;

import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

import com.surco.api.domain.model.exception.ReglaNegocioException;

/** Todos los errores salen como {"mensaje": "..."} en español, para mostrarlos tal cual en la app. */
@RestControllerAdvice
class ManejadorErrores {

    @ExceptionHandler(MethodArgumentNotValidException.class)
    ResponseEntity<Map<String, String>> validacion(MethodArgumentNotValidException e) {
        var error = e.getBindingResult().getFieldErrors().stream().findFirst();
        return respuesta(HttpStatus.BAD_REQUEST, error.map(f -> f.getDefaultMessage()).orElse("Datos inválidos."));
    }

    /**
     * Parámetros de la dirección que no cumplen su restricción, como un periodo de cero días.
     *
     * <p>Sin esto Spring los deja salir como error 500, que le dice al cliente que el servidor se
     * rompió cuando lo que pasó es que la petición venía mal.
     */
    @ExceptionHandler(ConstraintViolationException.class)
    ResponseEntity<Map<String, String>> parametroInvalido(ConstraintViolationException e) {
        var mensaje = e.getConstraintViolations().stream()
            .findFirst()
            .map(ConstraintViolation::getMessage)
            .orElse("Datos inválidos.");
        return respuesta(HttpStatus.BAD_REQUEST, mensaje);
    }

    @ExceptionHandler(ReglaNegocioException.class)
    ResponseEntity<Map<String, String>> reglaNegocio(ReglaNegocioException e) {
        var status = switch (e.getTipo()) {
            case CELULAR_REGISTRADO -> HttpStatus.CONFLICT;
            case CREDENCIALES_INVALIDAS -> HttpStatus.UNAUTHORIZED;
            case NOMBRE_PRODUCTO_INVALIDO -> HttpStatus.BAD_REQUEST;
            case PRECIO_NO_EXISTE -> HttpStatus.NOT_FOUND;
            case PRECIO_DE_OTRA_PERSONA -> HttpStatus.FORBIDDEN;
            case DEMASIADOS_INTENTOS -> HttpStatus.TOO_MANY_REQUESTS;
            case AUTORIZACION_REQUERIDA -> HttpStatus.BAD_REQUEST;
            case EVENTO_INVALIDO -> HttpStatus.BAD_REQUEST;
            case CALIFICACION_INVALIDA -> HttpStatus.BAD_REQUEST;
            case SOLO_ADMINISTRADORES -> HttpStatus.FORBIDDEN;
            case REGISTRO_CERRADO -> HttpStatus.FORBIDDEN;
            case CUENTA_NO_EXISTE -> HttpStatus.NOT_FOUND;
            case PRECIO_MUY_VIEJO -> HttpStatus.BAD_REQUEST;
        };
        return respuesta(status, e.getMessage());
    }

    /**
     * Lo que la base de datos rechaza por sus restricciones. Casi siempre es un producto, mercado o
     * unidad que no existe (llave foránea); también puede ser un dato único que llegó repetido
     * entre la validación y el guardado, como el mismo celular creado dos veces a la vez.
     */
    @ExceptionHandler(DataIntegrityViolationException.class)
    ResponseEntity<Map<String, String>> integridad(DataIntegrityViolationException e) {
        return respuesta(HttpStatus.BAD_REQUEST,
            "No se pudo guardar: el producto, el mercado o la unidad no existen, o ese dato ya estaba registrado.");
    }

    private static ResponseEntity<Map<String, String>> respuesta(HttpStatus status, String mensaje) {
        return ResponseEntity.status(status).body(Map.of("mensaje", mensaje));
    }
}
