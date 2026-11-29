package com.surco.api.domain.usecase.usuario;

import com.surco.api.domain.model.usuario.PermisoAdministrador;
import com.surco.api.domain.model.exception.ReglaNegocioException;
import com.surco.api.domain.model.usuario.Usuario;
import com.surco.api.domain.model.usuario.gateways.CifradorClaves;
import com.surco.api.domain.model.usuario.gateways.RepositorioCuentaAcceso;
import com.surco.api.domain.model.usuario.gateways.RepositorioIntentos;
import com.surco.api.domain.model.usuario.gateways.RepositorioUsuario;

/**
 * El equipo le pone una contraseña nueva a un productor que olvidó la suya.
 *
 * <p>En un piloto con personas mayores esto va a pasar, y sin esto la única salida sería entrar a
 * la base de datos a mano. No hay recuperación por correo porque las cuentas no tienen correo:
 * se identifican con el celular.
 */
public class CasoUsoRestablecerClave {

    private final RepositorioCuentaAcceso cuentas;
    private final RepositorioUsuario usuarios;
    private final RepositorioIntentos intentos;
    private final CifradorClaves cifrador;

    public CasoUsoRestablecerClave(RepositorioCuentaAcceso cuentas, RepositorioUsuario usuarios,
            RepositorioIntentos intentos, CifradorClaves cifrador) {
        this.cuentas = cuentas;
        this.usuarios = usuarios;
        this.intentos = intentos;
        this.cifrador = cifrador;
    }

    /**
     * @param quienCambia administrador autenticado, tomado del token
     * @param idUsuario cuenta a la que se le cambia la clave
     */
    public void ejecutar(Usuario quienCambia, Long idUsuario, String claveNueva) {
        PermisoAdministrador.exigir(usuarios, quienCambia);
        var duenio = cuentas.cambiarClave(idUsuario, cifrador.encriptar(claveNueva))
            .orElseThrow(() -> new ReglaNegocioException(ReglaNegocioException.Tipo.CUENTA_NO_EXISTE));
        // Si la persona quedó bloqueada de tanto intentar, la clave nueva no serviría de nada
        // hasta que pasara la ventana de quince minutos. El celular sale de la cuenta guardada y no
        // de la petición: así no se puede desbloquear un celular que no es el de esta cuenta.
        intentos.limpiar(duenio.telefono());
    }
}
