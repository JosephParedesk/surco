package com.surco.api.domain.model.monitoreo;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.time.Instant;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

import com.surco.api.domain.model.exception.ReglaNegocioException;

@DisplayName("Calificacion")
class CalificacionTest {

    private static final Instant AHORA = Instant.parse("2026-10-17T15:00:00Z");

    private static Calificacion conEstrellas(int estrellas) {
        return new Calificacion(null, "registrar_precio", estrellas, null, "abc-123", null, AHORA);
    }

    @ParameterizedTest
    @ValueSource(ints = {0, 6, -1, 100})
    @DisplayName("no acepta notas fuera de una a cinco estrellas")
    void rechazaEstrellasFueraDeRango(int estrellas) {
        assertThatThrownBy(() -> conEstrellas(estrellas))
            .isInstanceOf(ReglaNegocioException.class)
            .hasMessageContaining("1 a 5");
    }

    @ParameterizedTest
    @ValueSource(ints = {1, 3, 5})
    @DisplayName("acepta de una a cinco estrellas")
    void aceptaRango(int estrellas) {
        assertThat(conEstrellas(estrellas).estrellas()).isEqualTo(estrellas);
    }

    @Test
    @DisplayName("un comentario en blanco queda nulo, no como texto vacio")
    void comentarioEnBlancoQuedaNulo() {
        var calificacion = new Calificacion(null, "buscar", 4, "   ", "abc-123", null, AHORA);

        assertThat(calificacion.comentario()).isNull();
    }

    @Test
    @DisplayName("recorta el comentario al largo que acepta la columna")
    void recortaComentarioLargo() {
        var larguisimo = "a".repeat(Calificacion.LARGO_COMENTARIO + 200);

        var calificacion = new Calificacion(null, "buscar", 4, larguisimo, "abc-123", null, AHORA);

        assertThat(calificacion.comentario()).hasSize(Calificacion.LARGO_COMENTARIO);
    }

    @Test
    @DisplayName("exige saber de que dispositivo viene")
    void exigeDispositivo() {
        assertThatThrownBy(() -> new Calificacion(null, "buscar", 4, null, "  ", null, AHORA))
            .isInstanceOf(ReglaNegocioException.class);
    }
}
