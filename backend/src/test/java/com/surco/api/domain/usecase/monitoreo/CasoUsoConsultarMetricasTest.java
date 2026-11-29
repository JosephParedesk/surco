package com.surco.api.domain.usecase.monitoreo;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.time.Instant;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import com.surco.api.domain.model.exception.ReglaNegocioException;
import com.surco.api.domain.model.monitoreo.Metricas;
import com.surco.api.domain.model.monitoreo.gateways.RepositorioMonitoreo;
import com.surco.api.domain.model.usuario.Usuario;
import com.surco.api.domain.model.usuario.gateways.RepositorioUsuario;

@ExtendWith(MockitoExtension.class)
@DisplayName("CasoUsoConsultarMetricas")
class CasoUsoConsultarMetricasTest {

    private static final Instant HASTA = Instant.parse("2026-10-17T15:00:00Z");
    private static final Instant DESDE = HASTA.minusSeconds(30 * 86_400L);
    private static final Usuario EFRAIN = new Usuario(7L, "Don Efraín", null);

    @Mock
    RepositorioMonitoreo monitoreo;

    @Mock
    RepositorioUsuario usuarios;

    CasoUsoConsultarMetricas casoUso;

    @BeforeEach
    void crearCasoUso() {
        casoUso = new CasoUsoConsultarMetricas(monitoreo, usuarios);
    }

    @Test
    @DisplayName("una cuenta normal no ve el panel")
    void cuentaNormalNoPasa() {
        when(usuarios.esAdmin(7L)).thenReturn(false);

        assertThatThrownBy(() -> casoUso.ejecutar(EFRAIN, DESDE, HASTA))
            .isInstanceOf(ReglaNegocioException.class)
            .hasMessageContaining("administradores");

        verify(monitoreo, never()).metricas(any(), any(), anyInt());
    }

    @Test
    @DisplayName("sin sesion tampoco")
    void sinSesionNoPasa() {
        assertThatThrownBy(() -> casoUso.ejecutar(null, DESDE, HASTA))
            .isInstanceOf(ReglaNegocioException.class);

        verify(monitoreo, never()).metricas(any(), any(), anyInt());
    }

    @Test
    @DisplayName("una cuenta administradora recibe el resumen del periodo")
    void adminRecibeMetricas() {
        when(usuarios.esAdmin(7L)).thenReturn(true);
        when(monitoreo.metricas(DESDE, HASTA, CasoUsoConsultarMetricas.TOPE)).thenReturn(Metricas.VACIAS);

        assertThat(casoUso.ejecutar(EFRAIN, DESDE, HASTA)).isEqualTo(Metricas.VACIAS);
    }
}
