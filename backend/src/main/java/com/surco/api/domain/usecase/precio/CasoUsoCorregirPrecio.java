package com.surco.api.domain.usecase.precio;

import com.surco.api.domain.model.exception.ReglaNegocioException;
import com.surco.api.domain.model.precio.PrecioReportado;
import com.surco.api.domain.model.precio.RegistroPrecio;
import com.surco.api.domain.model.precio.Tendencia;
import com.surco.api.domain.model.precio.gateways.RepositorioRegistroPrecio;
import com.surco.api.domain.model.usuario.Usuario;

/** HU-15: el productor corrige un precio que digitó mal. */
public class CasoUsoCorregirPrecio {

    private final RepositorioRegistroPrecio registros;

    public CasoUsoCorregirPrecio(RepositorioRegistroPrecio registros) {
        this.registros = registros;
    }

    /**
     * Cambia el precio de un registro propio.
     *
     * <p>La tendencia no se vuelve a calcular sola: la que tenía se guardó comparando con el precio
     * anterior en ese momento, y recalcularla hoy compararía contra el propio registro. Si el
     * productor también se equivocó en la flecha, la envía corregida.
     *
     * @param idRegistro precio a corregir
     * @param precio valor corregido, en pesos
     * @param tendencia tendencia corregida, o null para conservar la que tenía
     * @param autor productor autenticado, tomado del token de sesión
     * @return el precio corregido, con el nombre de quien lo reportó
     * @throws ReglaNegocioException si el precio no existe o lo reportó otra persona
     */
    public PrecioReportado ejecutar(Long idRegistro, int precio, Tendencia tendencia, Usuario autor) {
        var registro = registros.porId(idRegistro)
            .orElseThrow(() -> new ReglaNegocioException(ReglaNegocioException.Tipo.PRECIO_NO_EXISTE));
        registro.exigirQueSeaDe(autor);
        var corregido = registros.guardar(registro.conPrecio(precio, tendencia));
        return new PrecioReportado(corregido, autor.nombre());
    }
}
