package com.surco.api.domain.usecase.usuario;

import java.time.Clock;

import com.surco.api.domain.model.exception.ReglaNegocioException;
import com.surco.api.domain.model.usuario.Sesion;
import com.surco.api.domain.model.usuario.gateways.RepositorioCuentaAcceso;
import com.surco.api.domain.model.usuario.gateways.CifradorClaves;
import com.surco.api.domain.model.usuario.gateways.GeneradorToken;
import com.surco.api.domain.model.usuario.gateways.RepositorioIntentos;

/** HU-05: iniciar sesión con celular y contraseña. */
public class CasoUsoIniciarSesion {

    private final RepositorioCuentaAcceso cuentas;
    private final CifradorClaves cifrador;
    private final GeneradorToken tokens;
    private final RepositorioIntentos intentos;
    private final Clock reloj;

    public CasoUsoIniciarSesion(RepositorioCuentaAcceso cuentas, CifradorClaves cifrador, GeneradorToken tokens,
            RepositorioIntentos intentos, Clock reloj) {
        this.cuentas = cuentas;
        this.cifrador = cifrador;
        this.tokens = tokens;
        this.intentos = intentos;
        this.reloj = reloj;
    }

    /**
     * Valida las credenciales del productor y abre la sesión.
     *
     * <p>Un celular que no existe y una clave incorrecta producen el mismo error, para no revelar qué celulares
     * están registrados.
     *
     * <p>Después de {@link com.surco.api.domain.model.usuario.IntentosFallidos#MAXIMO} intentos
     * fallidos seguidos, ese celular queda bloqueado quince minutos: sin eso, cualquiera con el número de un
     * productor puede probar contraseñas hasta acertar. El bloqueo se avisa con un error distinto del de
     * credenciales, porque al productor que olvidó su clave hay que decirle que espere, no que se equivocó
     * otra vez.
     *
     * @param telefono celular con el que se creó la cuenta
     * @param clave contraseña en texto plano; se compara contra el hash guardado
     * @return la sesión con el token y los datos del productor
     * @throws ReglaNegocioException si hay demasiados intentos, si el celular no existe o si la clave no coincide
     */
    public Sesion ejecutar(String telefono, String clave) {
        var ahora = reloj.instant();
        var llevados = intentos.de(telefono);
        if (llevados.bloqueadoEn(ahora)) {
            throw new ReglaNegocioException(ReglaNegocioException.Tipo.DEMASIADOS_INTENTOS);
        }
        var cuenta = cuentas.buscarPorTelefono(telefono)
            .filter(c -> cifrador.coincide(clave, c.claveHash()));
        if (cuenta.isEmpty()) {
            intentos.guardar(telefono, llevados.conFalloEn(ahora));
            throw new ReglaNegocioException(ReglaNegocioException.Tipo.CREDENCIALES_INVALIDAS);
        }
        // Entró: el contador vuelve a cero.
        intentos.limpiar(telefono);
        return new Sesion(tokens.generar(cuenta.get().usuario()), cuenta.get().usuario());
    }
}
