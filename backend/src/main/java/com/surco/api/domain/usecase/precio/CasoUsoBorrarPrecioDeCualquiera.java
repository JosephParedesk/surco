package com.surco.api.domain.usecase.precio;

import com.surco.api.domain.model.usuario.PermisoAdministrador;
import com.surco.api.domain.model.exception.ReglaNegocioException;
import com.surco.api.domain.model.precio.gateways.RepositorioRegistroPrecio;
import com.surco.api.domain.model.usuario.Usuario;
import com.surco.api.domain.model.usuario.gateways.RepositorioUsuario;

/**
 * El equipo borra un precio equivocado, sea de quien sea.
 *
 * <p>No reemplaza a {@link CasoUsoBorrarPrecio}, que sigue dejando que cada quien borre lo suyo y
 * solo lo suyo (HU-15). Este existe porque un precio mal digitado tuerce la estadística del
 * tablero y quien lo reportó puede no enterarse nunca.
 */
public class CasoUsoBorrarPrecioDeCualquiera {

    private final RepositorioRegistroPrecio registros;
    private final RepositorioUsuario usuarios;

    public CasoUsoBorrarPrecioDeCualquiera(RepositorioRegistroPrecio registros, RepositorioUsuario usuarios) {
        this.registros = registros;
        this.usuarios = usuarios;
    }

    public void ejecutar(Long idRegistro, Usuario quienBorra) {
        PermisoAdministrador.exigir(usuarios, quienBorra);
        var registro = registros.porId(idRegistro)
            .orElseThrow(() -> new ReglaNegocioException(ReglaNegocioException.Tipo.PRECIO_NO_EXISTE));
        registros.eliminar(registro.id());
    }
}
