package com.surco.api.domain.usecase.usuario;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Captor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import com.surco.api.domain.model.exception.ReglaNegocioException;
import com.surco.api.domain.model.usuario.AutorizacionDatos;
import com.surco.api.domain.model.usuario.CuentaAcceso;
import com.surco.api.domain.model.usuario.Usuario;
import com.surco.api.domain.model.usuario.gateways.CifradorClaves;
import com.surco.api.domain.model.usuario.gateways.GeneradorToken;
import com.surco.api.domain.model.usuario.gateways.RepositorioCuentaAcceso;

@ExtendWith(MockitoExtension.class)
@DisplayName("CasoUsoCrearCuenta (HU-06, HU-09)")
class CasoUsoCrearCuentaTest {

    private static final Instant AHORA = Instant.parse("2026-10-11T08:00:00Z");

    @Mock
    RepositorioCuentaAcceso cuentas;

    @Mock
    CifradorClaves cifrador;

    @Mock
    GeneradorToken tokens;

    CasoUsoCrearCuenta casoUso;

    @Captor
    ArgumentCaptor<Usuario> usuarioNuevo;

    @Captor
    ArgumentCaptor<AutorizacionDatos> autorizacion;

    @BeforeEach
    void crearCasoUso() {
        casoUso = new CasoUsoCrearCuenta(cuentas, cifrador, tokens, Clock.fixed(AHORA, ZoneOffset.UTC), true);
    }

    @Test
    @DisplayName("guarda el usuario con la clave cifrada (nunca la clave plana) y devuelve la sesión")
    void creaCuentaYDevuelveSesion() {
        var guardado = new Usuario(7L, "Don Efraín", "3001234567");
        when(cuentas.existeTelefono("3001234567")).thenReturn(false);
        when(cifrador.encriptar("secreta1")).thenReturn("hash-bcrypt");
        when(cuentas.crear(any(), anyString(), any()))
            .thenReturn(new CuentaAcceso(guardado, "hash-bcrypt", AHORA));
        when(tokens.generar(guardado)).thenReturn("token-123");

        var sesion = casoUso.ejecutar("  Don Efraín ", "3001234567", "secreta1", true);

        assertThat(sesion.token()).isEqualTo("token-123");
        assertThat(sesion.usuario()).isEqualTo(guardado);
        verify(cuentas).crear(usuarioNuevo.capture(), org.mockito.ArgumentMatchers.eq("hash-bcrypt"),
            autorizacion.capture());
        assertThat(usuarioNuevo.getValue()).isEqualTo(new Usuario(null, "Don Efraín", "3001234567"));
    }

    @Test
    @DisplayName("HU-09: queda constancia de cuándo autorizó y qué versión de la política aceptó")
    void guardaLaConstanciaDeLaAutorizacion() {
        var guardado = new Usuario(7L, "Ana", "3001234567");
        when(cuentas.existeTelefono("3001234567")).thenReturn(false);
        when(cifrador.encriptar("secreta1")).thenReturn("hash-bcrypt");
        when(cuentas.crear(any(), anyString(), any()))
            .thenReturn(new CuentaAcceso(guardado, "hash-bcrypt", AHORA));
        when(tokens.generar(guardado)).thenReturn("token-123");

        casoUso.ejecutar("Ana", "3001234567", "secreta1", true);

        verify(cuentas).crear(any(), anyString(), autorizacion.capture());
        assertThat(autorizacion.getValue())
            .isEqualTo(new AutorizacionDatos(AHORA, AutorizacionDatos.VERSION_VIGENTE));
    }

    @Test
    @DisplayName("HU-09: sin autorización no se crea la cuenta, ni siquiera se mira el celular")
    void sinAutorizacionNoHayCuenta() {
        assertThatThrownBy(() -> casoUso.ejecutar("Ana", "3001234567", "secreta1", false))
            .isInstanceOfSatisfying(ReglaNegocioException.class, e -> {
                assertThat(e.getTipo()).isEqualTo(ReglaNegocioException.Tipo.AUTORIZACION_REQUERIDA);
                assertThat(e.getMessage())
                    .isEqualTo("Debe autorizar el tratamiento de sus datos para crear la cuenta.");
            });

        verifyNoInteractions(cuentas, cifrador, tokens);
    }

    @Test
    @DisplayName("celular ya registrado: error CELULAR_REGISTRADO y no cifra, no guarda ni emite token")
    void celularRepetido() {
        when(cuentas.existeTelefono("3001234567")).thenReturn(true);

        assertThatThrownBy(() -> casoUso.ejecutar("Ana", "3001234567", "secreta1", true))
            .isInstanceOfSatisfying(ReglaNegocioException.class,
                e -> assertThat(e.getTipo()).isEqualTo(ReglaNegocioException.Tipo.CELULAR_REGISTRADO));

        verify(cuentas, never()).crear(any(), any(), any());
        verifyNoInteractions(cifrador, tokens);
    }

    @Test
    @DisplayName("con el registro cerrado nadie puede crearse una cuenta por su cuenta")
    void registroCerrado() {
        var cerrado = new CasoUsoCrearCuenta(cuentas, cifrador, tokens,
            Clock.fixed(AHORA, ZoneOffset.UTC), false);

        assertThatThrownBy(() -> cerrado.ejecutar("Don Efraín", "3001234567", "secreta1", true))
            .isInstanceOf(ReglaNegocioException.class)
            .hasMessageContaining("equipo del proyecto");

        verifyNoInteractions(cuentas);
    }
}
