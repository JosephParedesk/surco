package com.surco.api.domain.usecase.precio;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.Optional;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Captor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import com.surco.api.domain.model.exception.ReglaNegocioException;
import com.surco.api.domain.model.precio.NuevoPrecio;
import com.surco.api.domain.model.precio.RegistroPrecio;
import com.surco.api.domain.model.precio.Tendencia;
import com.surco.api.domain.model.precio.gateways.AvisadorDePrecios;
import com.surco.api.domain.model.precio.gateways.RepositorioRegistroPrecio;
import com.surco.api.domain.model.usuario.Usuario;

@ExtendWith(MockitoExtension.class)
@DisplayName("CasoUsoRegistrarPrecio (HU-04, HU-08)")
class CasoUsoRegistrarPrecioTest {

    private static final Instant AHORA = Instant.parse("2026-09-13T12:55:00Z");
    private static final Usuario EFRAIN = new Usuario(7L, "Don Efraín", null);

    @Mock
    RepositorioRegistroPrecio registros;

    @Mock
    AvisadorDePrecios avisos;

    @Captor
    ArgumentCaptor<RegistroPrecio> guardado;

    CasoUsoRegistrarPrecio casoUso;

    @BeforeEach
    void crearCasoUso() {
        casoUso = new CasoUsoRegistrarPrecio(registros, avisos, Clock.fixed(AHORA, ZoneOffset.UTC));
    }

    @Test
    @DisplayName("sin tendencia marcada la calcula contra el último precio; guarda autor y fecha")
    void calculaTendenciaContraElAnterior() {
        cuandoElUltimoPrecioEs(38000);
        guardarDevuelveLoMismo();

        var reportado = casoUso.ejecutar(new NuevoPrecio(6L, 4L, 4L, 40000, null), EFRAIN);

        assertThat(reportado.registro().tendencia()).isEqualTo(Tendencia.SUBE);
        assertThat(reportado.reportadoPor()).isEqualTo("Don Efraín");
        verify(registros).guardar(guardado.capture(), isNull());
        assertThat(guardado.getValue())
            .isEqualTo(new RegistroPrecio(null, 6L, 4L, 7L, 4L, 40000, Tendencia.SUBE, AHORA));
    }

    @Test
    @DisplayName("el primer precio de un producto en un mercado queda IGUAL")
    void primerPrecioQuedaIgual() {
        when(registros.ultimo(6L, 4L, 4L)).thenReturn(Optional.empty());
        guardarDevuelveLoMismo();

        var reportado = casoUso.ejecutar(new NuevoPrecio(6L, 4L, 4L, 40000, null), EFRAIN);

        assertThat(reportado.registro().tendencia()).isEqualTo(Tendencia.IGUAL);
    }

    @Test
    @DisplayName("si el productor marca la tendencia, se respeta")
    void respetaLaTendenciaDelProductor() {
        cuandoElUltimoPrecioEs(38000);
        guardarDevuelveLoMismo();

        var reportado = casoUso.ejecutar(new NuevoPrecio(6L, 4L, 4L, 40000, Tendencia.BAJA), EFRAIN);

        assertThat(reportado.registro().tendencia()).isEqualTo(Tendencia.BAJA);
    }

    @Test
    @DisplayName("después de guardar avisa a quien sigue ese producto (HU-13)")
    void avisaAQuienSigueElProducto() {
        cuandoElUltimoPrecioEs(38000);
        guardarDevuelveLoMismo();

        casoUso.ejecutar(new NuevoPrecio(6L, 4L, 4L, 40000, null), EFRAIN);

        // El aviso lleva el precio ya guardado, con su id y su fecha, no el que venía en la petición.
        verify(avisos).precioNuevo(new RegistroPrecio(null, 6L, 4L, 7L, 4L, 40000, Tendencia.SUBE, AHORA));
    }

    @Test
    @DisplayName("HU-12: un reenvío con la misma clave devuelve el precio que ya llegó, sin guardar ni avisar")
    void reenvioNoDuplica() {
        var yaGuardado = new RegistroPrecio(9L, 6L, 4L, 7L, 4L, 40000, Tendencia.SUBE, AHORA);
        when(registros.porClaveEnvio(7L, "clave-1")).thenReturn(Optional.of(yaGuardado));

        var reportado = casoUso.ejecutar(new NuevoPrecio(6L, 4L, 4L, 40000, null, "clave-1", AHORA), EFRAIN);

        assertThat(reportado.registro()).isEqualTo(yaGuardado);
        verify(registros, never()).guardar(any(), any());
        verify(avisos, never()).precioNuevo(any());
    }

    @Test
    @DisplayName("HU-12: el precio guardado sin señal queda con la hora en que se guardó en el celular")
    void guardadoSinSenalConservaSuHora() {
        cuandoElUltimoPrecioEs(38000);
        guardarDevuelveLoMismo();
        var temprano = AHORA.minus(Duration.ofHours(6));

        casoUso.ejecutar(new NuevoPrecio(6L, 4L, 4L, 40000, null, "clave-2", temprano), EFRAIN);

        verify(registros).guardar(guardado.capture(), eq("clave-2"));
        assertThat(guardado.getValue().fechaRegistro()).isEqualTo(temprano);
    }

    @Test
    @DisplayName("HU-12: una hora del celular en el futuro se toma como ahora")
    void horaFuturaSeTomaComoAhora() {
        cuandoElUltimoPrecioEs(38000);
        guardarDevuelveLoMismo();

        casoUso.ejecutar(new NuevoPrecio(6L, 4L, 4L, 40000, null, "clave-3", AHORA.plus(Duration.ofHours(2))), EFRAIN);

        verify(registros).guardar(guardado.capture(), eq("clave-3"));
        assertThat(guardado.getValue().fechaRegistro()).isEqualTo(AHORA);
    }

    @Test
    @DisplayName("HU-12: un precio de hace más de una semana ya no se registra")
    void precioMuyViejoSeRechaza() {
        var viejo = new NuevoPrecio(6L, 4L, 4L, 40000, null, "clave-4", AHORA.minus(Duration.ofDays(8)));

        assertThatThrownBy(() -> casoUso.ejecutar(viejo, EFRAIN))
            .isInstanceOf(ReglaNegocioException.class)
            .hasMessage("Ese precio es de hace más de una semana y ya no se puede registrar.");
        verify(registros, never()).guardar(any(), any());
    }

    private void cuandoElUltimoPrecioEs(int precio) {
        when(registros.ultimo(6L, 4L, 4L))
            .thenReturn(Optional.of(new RegistroPrecio(1L, 6L, 4L, 2L, 4L, precio, Tendencia.IGUAL, AHORA)));
    }

    private void guardarDevuelveLoMismo() {
        when(registros.guardar(any(), any())).thenAnswer(inv -> inv.getArgument(0));
    }
}
