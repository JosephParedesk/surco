package com.surco.api.infraestructure.exception;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import java.util.List;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.validation.BindingResult;
import org.springframework.validation.FieldError;
import org.springframework.web.bind.MethodArgumentNotValidException;

import com.surco.api.domain.model.exception.ReglaNegocioException;

@DisplayName("ManejadorErrores: errores como {\"mensaje\": ...} en español")
class ManejadorErroresTest {

    private final ManejadorErrores handler = new ManejadorErrores();

    @Test
    @DisplayName("validación: 400 con el mensaje del primer campo inválido")
    void validacion() {
        var campos = mock(BindingResult.class);
        when(campos.getFieldErrors()).thenReturn(List.of(
            new FieldError("registro", "telefono", "El celular debe tener 10 números y empezar por 3.")));
        var excepcion = mock(MethodArgumentNotValidException.class);
        when(excepcion.getBindingResult()).thenReturn(campos);

        var respuesta = handler.validacion(excepcion);

        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
        assertThat(respuesta.getBody()).containsEntry("mensaje", "El celular debe tener 10 números y empezar por 3.");
    }

    @Test
    @DisplayName("reglas de negocio: celular repetido 409 y credenciales inválidas 401")
    void reglasDeNegocio() {
        var repetido = handler.reglaNegocio(new ReglaNegocioException(ReglaNegocioException.Tipo.CELULAR_REGISTRADO));
        var invalidas = handler.reglaNegocio(new ReglaNegocioException(ReglaNegocioException.Tipo.CREDENCIALES_INVALIDAS));

        assertThat(repetido.getStatusCode()).isEqualTo(HttpStatus.CONFLICT);
        assertThat(repetido.getBody()).containsEntry("mensaje", "Ya existe una cuenta con ese celular.");
        assertThat(invalidas.getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);
        assertThat(invalidas.getBody()).containsEntry("mensaje", "Número o contraseña incorrectos.");
    }

    @Test
    @DisplayName("id de producto, mercado o unidad inexistente: 400 entendible")
    void integridad() {
        var respuesta = handler.integridad(new DataIntegrityViolationException("fk_registro_producto"));

        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
        assertThat(respuesta.getBody()).containsEntry("mensaje", "No se pudo guardar: el producto, el mercado o la unidad no existen, o ese dato ya estaba registrado.");
    }
}
