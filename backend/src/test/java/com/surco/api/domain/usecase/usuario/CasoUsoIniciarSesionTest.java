package com.surco.api.domain.usecase.usuario;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.lenient;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.HashMap;
import java.util.Map;
import java.util.Optional;

import org.assertj.core.api.ThrowableAssert.ThrowingCallable;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import com.surco.api.domain.model.exception.ReglaNegocioException;
import com.surco.api.domain.model.usuario.CuentaAcceso;
import com.surco.api.domain.model.usuario.IntentosFallidos;
import com.surco.api.domain.model.usuario.Usuario;
import com.surco.api.domain.model.usuario.gateways.CifradorClaves;
import com.surco.api.domain.model.usuario.gateways.GeneradorToken;
import com.surco.api.domain.model.usuario.gateways.RepositorioCuentaAcceso;
import com.surco.api.domain.model.usuario.gateways.RepositorioIntentos;

@ExtendWith(MockitoExtension.class)
@DisplayName("CasoUsoIniciarSesion (HU-05)")
class CasoUsoIniciarSesionTest {

    private static final Instant AHORA = Instant.parse("2026-10-11T08:00:00Z");
    private static final Usuario JORGE = new Usuario(3L, "Don Jorge", "3100000002");
    private static final CuentaAcceso CUENTA_JORGE = new CuentaAcceso(JORGE, "hash", AHORA);

    /** Los intentos se guardan en un mapa: probar la regla no necesita Spring ni base de datos. */
    private final Map<String, IntentosFallidos> anotados = new HashMap<>();

    private final RepositorioIntentos intentos = new RepositorioIntentos() {
        @Override
        public IntentosFallidos de(String telefono) {
            return anotados.getOrDefault(telefono, IntentosFallidos.NINGUNO);
        }

        @Override
        public void guardar(String telefono, IntentosFallidos valor) {
            anotados.put(telefono, valor);
        }

        @Override
        public void limpiar(String telefono) {
            anotados.remove(telefono);
        }
    };

    @Mock
    RepositorioCuentaAcceso cuentas;

    @Mock
    CifradorClaves cifrador;

    @Mock
    GeneradorToken tokens;

    CasoUsoIniciarSesion casoUso;

    @BeforeEach
    void crearCasoUso() {
        casoUso = new CasoUsoIniciarSesion(cuentas, cifrador, tokens, intentos, Clock.fixed(AHORA, ZoneOffset.UTC));
    }

    @Test
    @DisplayName("con la clave correcta devuelve la sesión")
    void claveCorrecta() {
        claveValida();

        var sesion = casoUso.ejecutar("3100000002", "secreta1");

        assertThat(sesion.token()).isEqualTo("token-123");
        assertThat(sesion.usuario().nombre()).isEqualTo("Don Jorge");
    }

    @Test
    @DisplayName("con la clave incorrecta: CREDENCIALES_INVALIDAS y no emite token")
    void claveIncorrecta() {
        claveInvalida();

        assertError(() -> casoUso.ejecutar("3100000002", "mala"),
            ReglaNegocioException.Tipo.CREDENCIALES_INVALIDAS, "Número o contraseña incorrectos.");

        verifyNoInteractions(tokens);
    }

    @Test
    @DisplayName("celular no registrado: el mismo error, para no revelar qué celulares existen")
    void celularNoRegistrado() {
        when(cuentas.buscarPorTelefono("3999999999")).thenReturn(Optional.empty());

        assertError(() -> casoUso.ejecutar("3999999999", "secreta1"),
            ReglaNegocioException.Tipo.CREDENCIALES_INVALIDAS, "Número o contraseña incorrectos.");

        verifyNoInteractions(cifrador, tokens);
    }

    @Test
    @DisplayName("al sexto intento seguido el celular queda bloqueado, no se prueba la clave")
    void bloqueaDespuesDeCincoIntentos() {
        claveInvalida();
        for (var i = 0; i < IntentosFallidos.MAXIMO; i++) {
            assertError(() -> casoUso.ejecutar("3100000002", "mala"),
                ReglaNegocioException.Tipo.CREDENCIALES_INVALIDAS, "Número o contraseña incorrectos.");
        }

        assertError(() -> casoUso.ejecutar("3100000002", "mala"),
            ReglaNegocioException.Tipo.DEMASIADOS_INTENTOS,
            "Demasiados intentos. Espere quince minutos y vuelva a intentar.");
    }

    @Test
    @DisplayName("el bloqueo se vence solo: pasados quince minutos se puede volver a intentar")
    void elBloqueoSeVence() {
        anotados.put("3100000002", new IntentosFallidos(IntentosFallidos.MAXIMO, AHORA));
        // Quince minutos y un segundo después del último intento.
        casoUso = new CasoUsoIniciarSesion(cuentas, cifrador, tokens, intentos,
            Clock.fixed(AHORA.plus(IntentosFallidos.VENTANA).plus(Duration.ofSeconds(1)), ZoneOffset.UTC));
        claveValida();

        assertThat(casoUso.ejecutar("3100000002", "secreta1").token()).isEqualTo("token-123");
    }

    @Test
    @DisplayName("entrar bien borra el contador: equivocarse y acertar no deja huella")
    void entrarLimpiaElContador() {
        anotados.put("3100000002", new IntentosFallidos(3, AHORA));
        claveValida();

        casoUso.ejecutar("3100000002", "secreta1");

        assertThat(anotados).isEmpty();
    }

    @Test
    @DisplayName("el bloqueo es por celular: a otro productor no lo afecta")
    void elBloqueoEsPorCelular() {
        anotados.put("3100000002", new IntentosFallidos(IntentosFallidos.MAXIMO, AHORA));
        when(cuentas.buscarPorTelefono("3100000009")).thenReturn(Optional.empty());

        assertError(() -> casoUso.ejecutar("3100000009", "secreta1"),
            ReglaNegocioException.Tipo.CREDENCIALES_INVALIDAS, "Número o contraseña incorrectos.");
    }

    private void claveValida() {
        lenient().when(cuentas.buscarPorTelefono("3100000002")).thenReturn(Optional.of(CUENTA_JORGE));
        lenient().when(cifrador.coincide("secreta1", "hash")).thenReturn(true);
        lenient().when(tokens.generar(JORGE)).thenReturn("token-123");
    }

    private void claveInvalida() {
        lenient().when(cuentas.buscarPorTelefono("3100000002")).thenReturn(Optional.of(CUENTA_JORGE));
        lenient().when(cifrador.coincide("mala", "hash")).thenReturn(false);
    }

    private static void assertError(ThrowingCallable llamada, ReglaNegocioException.Tipo tipo, String mensaje) {
        assertThatThrownBy(llamada).isInstanceOfSatisfying(ReglaNegocioException.class, e -> {
            assertThat(e.getTipo()).isEqualTo(tipo);
            assertThat(e.getMessage()).isEqualTo(mensaje);
        });
    }
}
