package com.surco.api.domain.usecase.precio;

import com.surco.api.domain.model.exception.ReglaNegocioException;
import com.surco.api.domain.model.precio.gateways.RepositorioRegistroPrecio;
import com.surco.api.domain.model.usuario.Usuario;

/** HU-15: el productor borra un precio que reportó por error. */
public class CasoUsoBorrarPrecio {

    private final RepositorioRegistroPrecio registros;

    public CasoUsoBorrarPrecio(RepositorioRegistroPrecio registros) {
        this.registros = registros;
    }

    /**
     * Borra un precio propio.
     *
     * <p>Se borra de verdad y no se marca como anulado: un precio equivocado que siguiera en la
     * base de datos seguiría contando en la estadística del tablero, que es justo lo que se quiere
     * evitar. Queda la constancia en el historial del productor mientras no lo borre.
     *
     * @param idRegistro precio a borrar
     * @param autor productor autenticado, tomado del token de sesión
     * @throws ReglaNegocioException si el precio no existe o lo reportó otra persona
     */
    public void ejecutar(Long idRegistro, Usuario autor) {
        var registro = registros.porId(idRegistro)
            .orElseThrow(() -> new ReglaNegocioException(ReglaNegocioException.Tipo.PRECIO_NO_EXISTE));
        registro.exigirQueSeaDe(autor);
        registros.eliminar(idRegistro);
    }
}
