package com.surco.api.domain.usecase.usuario;

import java.time.Clock;

import com.surco.api.domain.model.usuario.AutorizacionDatos;
import com.surco.api.domain.model.usuario.CuentaResumen;
import com.surco.api.domain.model.usuario.PermisoAdministrador;
import com.surco.api.domain.model.usuario.Usuario;
import com.surco.api.domain.model.usuario.gateways.CifradorClaves;
import com.surco.api.domain.model.usuario.gateways.RepositorioCuentaAcceso;
import com.surco.api.domain.model.usuario.gateways.RepositorioUsuario;

/**
 * El equipo del proyecto le crea la cuenta a un productor.
 *
 * <p>Reemplaza al registro abierto. En el piloto las cuentas se crean en los talleres, con la
 * persona presente, y no por internet: así se sabe quién es cada quien y los precios tienen un
 * nombre detrás.
 *
 * <p>Sobre la autorización de datos (Ley 1581): aquí no la da el titular tocando una casilla, la
 * da firmando el formato en el taller. Por eso quien crea la cuenta debe confirmar que esa firma
 * existe, y lo que se guarda es la constancia de esa autorización en papel. Marcar la casilla por
 * otra persona no sería una autorización válida.
 */
public class CasoUsoCrearCuentaDeProductor {

    private final RepositorioUsuario usuarios;
    private final AltaDeCuenta alta;

    public CasoUsoCrearCuentaDeProductor(RepositorioCuentaAcceso cuentas, RepositorioUsuario usuarios,
            CifradorClaves cifrador, Clock reloj) {
        this.usuarios = usuarios;
        this.alta = new AltaDeCuenta(cuentas, cifrador, reloj);
    }

    /**
     * @param quienCrea administrador autenticado, tomado del token
     * @param autorizacionFirmada si el productor firmó el formato de tratamiento de datos
     * @return la cuenta tal como quedó: recién creada, con la autorización vigente, sin permiso de
     *     administrador y sin precios reportados todavía
     */
    public CuentaResumen ejecutar(Usuario quienCrea, String nombre, String telefono, String clave,
            boolean autorizacionFirmada) {
        PermisoAdministrador.exigir(usuarios, quienCrea);
        var cuenta = alta.crear(nombre, telefono, clave, autorizacionFirmada);
        return new CuentaResumen(cuenta.usuario(), cuenta.fechaCreacion(), true, AutorizacionDatos.VERSION_VIGENTE,
            false, 0);
    }
}
