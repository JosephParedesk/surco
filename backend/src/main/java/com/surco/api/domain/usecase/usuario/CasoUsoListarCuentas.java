package com.surco.api.domain.usecase.usuario;

import java.util.List;

import com.surco.api.domain.model.usuario.PermisoAdministrador;
import com.surco.api.domain.model.usuario.CuentaResumen;
import com.surco.api.domain.model.usuario.Usuario;
import com.surco.api.domain.model.usuario.gateways.RepositorioCuentaAcceso;
import com.surco.api.domain.model.usuario.gateways.RepositorioUsuario;

/**
 * Las cuentas que existen, para el panel de administración.
 *
 * <p>Es también el registro con el que se demuestra la autorización de tratamiento de datos de
 * cada productor, que es lo que exige la Ley 1581.
 */
public class CasoUsoListarCuentas {

    private final RepositorioCuentaAcceso cuentas;
    private final RepositorioUsuario usuarios;

    public CasoUsoListarCuentas(RepositorioCuentaAcceso cuentas, RepositorioUsuario usuarios) {
        this.cuentas = cuentas;
        this.usuarios = usuarios;
    }

    public List<CuentaResumen> ejecutar(Usuario quienPregunta) {
        PermisoAdministrador.exigir(usuarios, quienPregunta);
        return cuentas.listar();
    }
}
