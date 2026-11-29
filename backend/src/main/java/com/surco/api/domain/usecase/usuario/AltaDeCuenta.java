package com.surco.api.domain.usecase.usuario;

import java.time.Clock;

import com.surco.api.domain.model.exception.ReglaNegocioException;
import com.surco.api.domain.model.usuario.AutorizacionDatos;
import com.surco.api.domain.model.usuario.CuentaAcceso;
import com.surco.api.domain.model.usuario.Usuario;
import com.surco.api.domain.model.usuario.gateways.CifradorClaves;
import com.surco.api.domain.model.usuario.gateways.RepositorioCuentaAcceso;

/**
 * Lo que tienen en común las dos formas de crear una cuenta: la que se crea uno mismo
 * ({@link CasoUsoCrearCuenta}) y la que crea el equipo en el taller ({@link CasoUsoCrearCuentaDeProductor}).
 *
 * <p>Sin autorización del tratamiento de datos no hay cuenta (HU-09, Ley 1581), un celular no se repite
 * y la contraseña se guarda solo como resumen.
 */
class AltaDeCuenta {

    private final RepositorioCuentaAcceso cuentas;
    private final CifradorClaves cifrador;
    private final Clock reloj;

    AltaDeCuenta(RepositorioCuentaAcceso cuentas, CifradorClaves cifrador, Clock reloj) {
        this.cuentas = cuentas;
        this.cifrador = cifrador;
        this.reloj = reloj;
    }

    /**
     * @param nombre nombre con el que aparecerá en los precios; se le quitan los espacios sobrantes
     * @param telefono celular de 10 dígitos que empieza por 3, ya validado en el controlador
     * @param clave contraseña en texto plano; se guarda solo su resumen
     * @param autorizo si hay autorización del tratamiento de datos (marcada por el titular o firmada en papel)
     * @return la cuenta creada, con el usuario ya identificado
     * @throws ReglaNegocioException si no hay autorización o si ya existe una cuenta con ese celular
     */
    CuentaAcceso crear(String nombre, String telefono, String clave, boolean autorizo) {
        if (!autorizo) {
            throw new ReglaNegocioException(ReglaNegocioException.Tipo.AUTORIZACION_REQUERIDA);
        }
        if (cuentas.existeTelefono(telefono)) {
            throw new ReglaNegocioException(ReglaNegocioException.Tipo.CELULAR_REGISTRADO);
        }
        var autorizacion = new AutorizacionDatos(reloj.instant(), AutorizacionDatos.VERSION_VIGENTE);
        return cuentas.crear(new Usuario(null, nombre.trim(), telefono), cifrador.encriptar(clave), autorizacion);
    }
}
