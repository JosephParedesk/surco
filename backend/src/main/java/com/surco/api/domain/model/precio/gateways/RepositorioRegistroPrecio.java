package com.surco.api.domain.model.precio.gateways;

import java.util.List;
import java.util.Optional;

import com.surco.api.domain.model.precio.RegistroPrecio;

public interface RepositorioRegistroPrecio {

    /**
     * @param registro precio a guardar, sin id
     * @return el mismo precio con el id que asignó la base de datos
     */
    default RegistroPrecio guardar(RegistroPrecio registro) {
        return guardar(registro, null);
    }

    /**
     * @param registro precio a guardar; sin id es nuevo, con id reemplaza al que ya existe
     * @param claveEnvio clave que le puso el celular al guardarlo sin señal (HU-12), o null
     * @return el mismo precio con el id que asignó la base de datos
     */
    RegistroPrecio guardar(RegistroPrecio registro, String claveEnvio);

    /**
     * HU-12: el precio que ese productor ya mandó con esa clave.
     *
     * @param idUsuario productor que lo mandó
     * @param claveEnvio clave que le puso su celular
     * @return el precio, o vacío si todavía no había llegado
     */
    Optional<RegistroPrecio> porClaveEnvio(Long idUsuario, String claveEnvio);

    /**
     * Sirve para calcular la tendencia de un precio nuevo.
     *
     * @param idProducto producto consultado
     * @param idMercado mercado donde se vendió
     * @param idUnidad unidad de venta (bulto, arroba, ...)
     * @return el último precio con esa combinación, o vacío si es el primero
     */
    Optional<RegistroPrecio> ultimo(Long idProducto, Long idMercado, Long idUnidad);

    /**
     * @param id identificador del precio
     * @return ese precio, o vacío si no existe o ya se borró
     */
    Optional<RegistroPrecio> porId(Long id);

    /**
     * Borra un precio reportado por error (HU-15).
     *
     * @param id identificador del precio a borrar
     */
    void eliminar(Long id);

    /**
     * @param maximo cantidad máxima de precios a devolver
     * @return los precios más recientes primero
     */
    List<RegistroPrecio> ultimos(int maximo);

    /**
     * @param idProducto producto del que se quiere el historial
     * @param maximo cantidad máxima de precios a devolver
     * @return los precios de ese producto, más recientes primero
     */
    List<RegistroPrecio> ultimosDeProducto(Long idProducto, int maximo);
}
