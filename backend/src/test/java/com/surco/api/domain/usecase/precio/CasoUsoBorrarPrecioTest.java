package com.surco.api.domain.usecase.precio;

import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.time.Instant;
import java.util.Optional;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import com.surco.api.domain.model.exception.ReglaNegocioException;
import com.surco.api.domain.model.precio.RegistroPrecio;
import com.surco.api.domain.model.precio.Tendencia;
import com.surco.api.domain.model.precio.gateways.RepositorioRegistroPrecio;
import com.surco.api.domain.model.usuario.Usuario;

@ExtendWith(MockitoExtension.class)
@DisplayName("CasoUsoBorrarPrecio (HU-15)")
class CasoUsoBorrarPrecioTest {

    private static final Instant AYER = Instant.parse("2026-10-08T12:55:00Z");
    private static final Usuario EFRAIN = new Usuario(7L, "Don Efraín", null);
    private static final Usuario ROSA = new Usuario(9L, "Doña Rosa", null);
    private static final RegistroPrecio DE_EFRAIN =
        new RegistroPrecio(3L, 6L, 4L, 7L, 4L, 40000, Tendencia.SUBE, AYER);

    @Mock
    RepositorioRegistroPrecio registros;

    CasoUsoBorrarPrecio casoUso;

    @BeforeEach
    void crearCasoUso() {
        casoUso = new CasoUsoBorrarPrecio(registros);
    }

    @Test
    @DisplayName("el productor borra un precio suyo")
    void borraElPropio() {
        when(registros.porId(3L)).thenReturn(Optional.of(DE_EFRAIN));

        casoUso.ejecutar(3L, EFRAIN);

        verify(registros).eliminar(3L);
    }

    @Test
    @DisplayName("nadie puede borrar el precio de otra persona")
    void noDejaBorrarElDeOtro() {
        when(registros.porId(3L)).thenReturn(Optional.of(DE_EFRAIN));

        assertThatThrownBy(() -> casoUso.ejecutar(3L, ROSA))
            .isInstanceOf(ReglaNegocioException.class)
            .hasMessage("Solo puede corregir o borrar los precios que usted reportó.");
        verify(registros, never()).eliminar(any());
    }

    @Test
    @DisplayName("un precio que ya no existe no se puede borrar")
    void avisaSiElPrecioNoExiste() {
        when(registros.porId(99L)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> casoUso.ejecutar(99L, EFRAIN))
            .isInstanceOf(ReglaNegocioException.class)
            .hasMessage("Ese precio ya no existe.");
        verify(registros, never()).eliminar(any());
    }
}
