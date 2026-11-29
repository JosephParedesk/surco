package com.surco.api.domain.usecase.precio;

import java.util.List;
import java.util.stream.Collectors;

import com.surco.api.domain.model.precio.PrecioReportado;
import com.surco.api.domain.model.precio.RegistroPrecio;
import com.surco.api.domain.model.precio.gateways.RepositorioRegistroPrecio;
import com.surco.api.domain.model.usuario.gateways.RepositorioUsuario;

/** HU-01 / HU-03 / HU-08: cualquier visitante consulta los precios, con el nombre de quien los reportó. */
public class CasoUsoConsultarPrecios {

    // DEUDA: últimos 500 sin paginar; paginar cuando el piloto supere ese volumen.
    public static final int MAXIMO = 500;

    private final RepositorioRegistroPrecio registros;
    private final RepositorioUsuario usuarios;

    public CasoUsoConsultarPrecios(RepositorioRegistroPrecio registros, RepositorioUsuario usuarios) {
        this.registros = registros;
        this.usuarios = usuarios;
    }

    /**
     * Devuelve los precios que ha reportado la comunidad, más recientes primero.
     *
     * @param idProducto id del producto para ver solo su historial; {@code null} para ver todos los productos
     * @return hasta {@value #MAXIMO} precios, cada uno con el nombre de quien lo reportó
     */
    public List<PrecioReportado> ejecutar(Long idProducto) {
        var lista = idProducto == null ? registros.ultimos(MAXIMO) : registros.ultimosDeProducto(idProducto, MAXIMO);
        var nombres = usuarios.nombresPorId(lista.stream().map(RegistroPrecio::idUsuario).collect(Collectors.toSet()));
        return lista.stream().map(r -> new PrecioReportado(r, nombres.get(r.idUsuario()))).toList();
    }
}
