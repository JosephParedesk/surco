package com.surco.api.domain.usecase.monitoreo;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import java.util.stream.IntStream;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Captor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import com.surco.api.domain.model.monitoreo.EventoUso;
import com.surco.api.domain.model.monitoreo.OrigenEvento;
import com.surco.api.domain.model.monitoreo.TipoEvento;
import com.surco.api.domain.model.monitoreo.gateways.RepositorioMonitoreo;

@ExtendWith(MockitoExtension.class)
@DisplayName("CasoUsoRegistrarEventos")
class CasoUsoRegistrarEventosTest {

    private static final Instant AHORA = Instant.parse("2026-10-17T15:00:00Z");

    @Mock
    RepositorioMonitoreo monitoreo;

    @Captor
    ArgumentCaptor<List<EventoUso>> guardados;

    CasoUsoRegistrarEventos casoUso;

    @BeforeEach
    void crearCasoUso() {
        casoUso = new CasoUsoRegistrarEventos(monitoreo, Clock.fixed(AHORA, ZoneOffset.UTC));
    }

    private static EventoUso evento(Instant fecha) {
        return new EventoUso(null, TipoEvento.VER_PRODUCTO, OrigenEvento.APP, "abc-123", null, 1L, null, null, fecha);
    }

    @Test
    @DisplayName("un lote vacio no toca la base de datos")
    void loteVacioNoGuarda() {
        casoUso.ejecutar(List.of());

        verify(monitoreo, never()).guardarEventos(any());
    }

    @Test
    @DisplayName("guarda el lote tal cual cuando las fechas son creibles")
    void guardaLoteNormal() {
        casoUso.ejecutar(List.of(evento(AHORA.minusSeconds(60)), evento(AHORA.minusSeconds(30))));

        verify(monitoreo).guardarEventos(guardados.capture());
        assertThat(guardados.getValue()).hasSize(2);
    }

    @Test
    @DisplayName("descarta lo que pase del tope del lote")
    void recortaLoteDemasiadoGrande() {
        var muchos = IntStream.range(0, CasoUsoRegistrarEventos.MAXIMO_POR_LOTE + 30)
            .mapToObj(i -> evento(AHORA.minusSeconds(i + 1)))
            .toList();

        casoUso.ejecutar(muchos);

        verify(monitoreo).guardarEventos(guardados.capture());
        assertThat(guardados.getValue()).hasSize(CasoUsoRegistrarEventos.MAXIMO_POR_LOTE);
    }

    @Test
    @DisplayName("un telefono con la hora adelantada no mete eventos en el futuro")
    void corrigeFechaEnElFuturo() {
        casoUso.ejecutar(List.of(evento(AHORA.plusSeconds(86_400))));

        verify(monitoreo).guardarEventos(guardados.capture());
        assertThat(guardados.getValue().get(0).fecha()).isEqualTo(AHORA);
    }

    @Test
    @DisplayName("un telefono con la hora muy atrasada no tuerce la grafica por dia")
    void corrigeFechaDemasiadoVieja() {
        casoUso.ejecutar(List.of(evento(AHORA.minus(CasoUsoRegistrarEventos.VENTANA).minusSeconds(1))));

        verify(monitoreo).guardarEventos(guardados.capture());
        assertThat(guardados.getValue().get(0).fecha()).isEqualTo(AHORA);
    }
}
