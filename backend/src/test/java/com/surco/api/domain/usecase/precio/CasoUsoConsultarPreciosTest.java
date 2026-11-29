package com.surco.api.domain.usecase.precio;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.tuple;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.Set;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import com.surco.api.domain.model.precio.RegistroPrecio;
import com.surco.api.domain.model.precio.Tendencia;
import com.surco.api.domain.model.precio.gateways.RepositorioRegistroPrecio;
import com.surco.api.domain.model.usuario.gateways.RepositorioUsuario;

@ExtendWith(MockitoExtension.class)
@DisplayName("CasoUsoConsultarPrecios (HU-01, HU-03, HU-08)")
class CasoUsoConsultarPreciosTest {

    @Mock
    RepositorioRegistroPrecio registros;

    @Mock
    RepositorioUsuario usuarios;

    @InjectMocks
    CasoUsoConsultarPrecios casoUso;

    @Test
    @DisplayName("sin producto: últimos 500 con el nombre de quien reportó cada precio")
    void consultarTodos() {
        when(registros.ultimos(500)).thenReturn(List.of(registro(2L, 7L), registro(1L, 8L)));
        when(usuarios.nombresPorId(Set.of(7L, 8L))).thenReturn(Map.of(7L, "Don Efraín", 8L, "Don Jorge"));

        var precios = casoUso.ejecutar(null);

        assertThat(precios).extracting(p -> p.registro().id(), p -> p.reportadoPor())
            .containsExactly(tuple(2L, "Don Efraín"), tuple(1L, "Don Jorge"));
        verify(registros, never()).ultimosDeProducto(anyLong(), anyInt());
    }

    @Test
    @DisplayName("con producto: consulta solo el historial de ese producto")
    void consultarPorProducto() {
        when(registros.ultimosDeProducto(6L, 500)).thenReturn(List.of(registro(1L, 7L)));
        when(usuarios.nombresPorId(Set.of(7L))).thenReturn(Map.of(7L, "Don Efraín"));

        var precios = casoUso.ejecutar(6L);

        assertThat(precios).singleElement().satisfies(p -> assertThat(p.reportadoPor()).isEqualTo("Don Efraín"));
        verify(registros, never()).ultimos(anyInt());
    }

    private static RegistroPrecio registro(long id, long idUsuario) {
        return new RegistroPrecio(id, 6L, 4L, idUsuario, 4L, 38000, Tendencia.IGUAL, Instant.parse("2026-10-09T15:00:00Z"));
    }
}
