
package com.surco.api.domain.usecase.monitoreo;

import java.time.Instant;

import com.surco.api.domain.model.usuario.PermisoAdministrador;
import com.surco.api.domain.model.monitoreo.Metricas;
import com.surco.api.domain.model.monitoreo.gateways.RepositorioMonitoreo;
import com.surco.api.domain.model.usuario.Usuario;
import com.surco.api.domain.model.usuario.gateways.RepositorioUsuario;

/**
 * El resumen de uso, solo para administradores.
 *
 * <p>Quién es administrador lo decide {@link com.surco.api.domain.model.usuario.PermisoAdministrador}.
 */
public class CasoUsoConsultarMetricas {

    /** Cuántas filas trae cada lista del panel. */
    public static final int TOPE = 15;

    private final RepositorioMonitoreo monitoreo;
    private final RepositorioUsuario usuarios;

    public CasoUsoConsultarMetricas(RepositorioMonitoreo monitoreo, RepositorioUsuario usuarios) {
        this.monitoreo = monitoreo;
        this.usuarios = usuarios;
    }

    /**
     * @param quienPregunta productor autenticado, tomado del token
     * @throws ReglaNegocioException si la cuenta no está marcada como administradora
     */
    public Metricas ejecutar(Usuario quienPregunta, Instant desde, Instant hasta) {
        PermisoAdministrador.exigir(usuarios, quienPregunta);
        return monitoreo.metricas(desde, hasta, TOPE);
    }
}
