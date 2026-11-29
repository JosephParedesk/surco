package com.surco.api.domain.usecase.precio;

import static org.assertj.core.api.Assertions.assertThat;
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
@DisplayName("CasoUsoCorregirPrecio (HU-15)")
class CasoUsoCorregirPrecioTest {

    private static final Instant AYER = Instant.parse("2026-10-08T12:55:00Z");
    private static final Usuario EFRAIN = new Usuario(7L, "Don Efraín", null);
    private static final Usuario ROSA = new Usuario(9L, "Doña Rosa", null);
    private static final RegistroPrecio DE_EFRAIN =
        new RegistroPrecio(3L, 6L, 4L, 7L, 4L, 40000, Tendencia.SUBE, AYER);

    @Mock
    RepositorioRegistroPrecio registros;

    CasoUsoCorregirPrecio casoUso;

    @BeforeEach
    void crearCasoUso() {
        casoUso = new CasoUsoCorregirPrecio(registros);
    }

    @Test
    @DisplayName("cambia el precio y conserva autor, mercado, unidad y fecha")
    void corrigeElPrecio() {
        when(registros.porId(3L)).thenReturn(Optional.of(DE_EFRAIN));
        when(registros.guardar(any())).thenAnswer(inv -> inv.getArgument(0));

        var reportado = casoUso.ejecutar(3L, 45000, null, EFRAIN);

        assertThat(reportado.registro())
            .isEqualTo(new RegistroPrecio(3L, 6L, 4L, 7L, 4L, 45000, Tendencia.SUBE, AYER));
        assertThat(reportado.reportadoPor()).isEqualTo("Don Efraín");
    }

    @Test
    @DisplayName("si el productor también corrige la flecha, se respeta")
    void corrigeTambienLaTendencia() {
        when(registros.porId(3L)).thenReturn(Optional.of(DE_EFRAIN));
        when(registros.guardar(any())).thenAnswer(inv -> inv.getArgument(0));

        var reportado = casoUso.ejecutar(3L, 35000, Tendencia.BAJA, EFRAIN);

        assertThat(reportado.registro().tendencia()).isEqualTo(Tendencia.BAJA);
    }

    @Test
    @DisplayName("nadie puede corregir el precio de otra persona")
    void noDejaCorregirElDeOtro() {
        when(registros.porId(3L)).thenReturn(Optional.of(DE_EFRAIN));

        assertThatThrownBy(() -> casoUso.ejecutar(3L, 45000, null, ROSA))
            .isInstanceOf(ReglaNegocioException.class)
            .hasMessage("Solo puede corregir o borrar los precios que usted reportó.");
        verify(registros, never()).guardar(any());
    }

    @Test
    @DisplayName("un precio que ya no existe no se puede corregir")
    void avisaSiElPrecioNoExiste() {
        when(registros.porId(99L)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> casoUso.ejecutar(99L, 45000, null, EFRAIN))
            .isInstanceOf(ReglaNegocioException.class)
            .hasMessage("Ese precio ya no existe.");
    }
}
