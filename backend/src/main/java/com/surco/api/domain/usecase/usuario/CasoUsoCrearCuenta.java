package com.surco.api.domain.usecase.usuario;

import java.time.Clock;

import com.surco.api.domain.model.exception.ReglaNegocioException;
import com.surco.api.domain.model.usuario.Sesion;
import com.surco.api.domain.model.usuario.gateways.RepositorioCuentaAcceso;
import com.surco.api.domain.model.usuario.gateways.CifradorClaves;
import com.surco.api.domain.model.usuario.gateways.GeneradorToken;

/**
 * HU-06: crear cuenta con nombre, celular y contraseña; queda con sesión iniciada.
 *
 * <p>En el piloto el registro abierto está <b>cerrado</b>: las cuentas las crea el equipo en los
 * talleres (ver {@link CasoUsoCrearCuentaDeProductor}), porque la autorización de tratamiento de
 * datos se recoge firmada y porque los precios deben tener detrás a una persona conocida. Se deja
 * como interruptor y no borrado para poder abrirlo si el proyecto crece más allá del piloto.
 */
public class CasoUsoCrearCuenta {

    private final AltaDeCuenta alta;
    private final GeneradorToken tokens;

    /** Si cualquiera puede crearse una cuenta por su cuenta. En el piloto, no. */
    private final boolean abierto;

    public CasoUsoCrearCuenta(RepositorioCuentaAcceso cuentas, CifradorClaves cifrador, GeneradorToken tokens,
            Clock reloj, boolean abierto) {
        this.alta = new AltaDeCuenta(cuentas, cifrador, reloj);
        this.tokens = tokens;
        this.abierto = abierto;
    }

    /**
     * Crea la cuenta del productor y la deja con sesión iniciada.
     *
     * <p>Sin autorización del tratamiento de datos no se crea la cuenta (HU-09). La regla vive aquí y no
     * solo en la pantalla: el nombre del productor queda visible para toda la comunidad junto a los precios que
     * reporta, y eso no puede depender de que una casilla esté marcada en un celular.
     *
     * @param nombre nombre con el que aparecerá en los precios que reporte; se le quitan los espacios sobrantes
     * @param telefono celular de 10 dígitos que empieza por 3, ya validado en el controlador
     * @param clave contraseña en texto plano; se guarda solo su hash
     * @param autorizaDatos si el productor autorizó el tratamiento de sus datos personales
     * @return la sesión con el token y los datos del productor
     * @throws ReglaNegocioException si no autorizó el tratamiento de datos o si ya existe una cuenta con ese celular
     */
    public Sesion ejecutar(String nombre, String telefono, String clave, boolean autorizaDatos) {
        if (!abierto) {
            throw new ReglaNegocioException(ReglaNegocioException.Tipo.REGISTRO_CERRADO);
        }
        var cuenta = alta.crear(nombre, telefono, clave, autorizaDatos);
        return new Sesion(tokens.generar(cuenta.usuario()), cuenta.usuario());
    }
}
