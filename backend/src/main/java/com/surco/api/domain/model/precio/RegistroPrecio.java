package com.surco.api.domain.model.precio;

import java.time.Instant;

import com.surco.api.domain.model.exception.ReglaNegocioException;
import com.surco.api.domain.model.usuario.Usuario;

/**
 * Precio reportado por un productor en un mercado.
 *
 * @param id identificador asignado por la base de datos; null mientras no se ha guardado
 * @param idProducto producto que se vendió
 * @param idMercado mercado donde se vendió
 * @param idUsuario productor que reportó el precio
 * @param idUnidad unidad de venta (kilo, libra, canastilla, bulto, arroba)
 * @param precio valor en pesos por unidad
 * @param tendencia si subió, bajó o quedó igual frente al precio anterior
 * @param fechaRegistro momento en que se registró, en UTC
 */
public record RegistroPrecio(Long id, Long idProducto, Long idMercado, Long idUsuario, Long idUnidad, int precio,
        Tendencia tendencia, Instant fechaRegistro) {

    /**
     * Un precio solo lo puede corregir o borrar quien lo reportó (HU-15).
     *
     * <p>La regla vive en el propio registro y no en el caso de uso para que valga igual en
     * cualquier operación que llegue a tocarlo.
     *
     * @param autor productor autenticado, tomado del token de sesión
     * @throws ReglaNegocioException si el precio lo reportó otra persona
     */
    public void exigirQueSeaDe(Usuario autor) {
        if (!idUsuario.equals(autor.id())) {
            throw new ReglaNegocioException(ReglaNegocioException.Tipo.PRECIO_DE_OTRA_PERSONA);
        }
    }

    /**
     * Copia del registro con otro precio y otra tendencia, conservando autor, mercado y fecha.
     *
     * @param nuevoPrecio valor corregido, en pesos
     * @param nuevaTendencia tendencia corregida; si es null se conserva la que tenía
     * @return el registro corregido, listo para guardar
     */
    public RegistroPrecio conPrecio(int nuevoPrecio, Tendencia nuevaTendencia) {
        return new RegistroPrecio(id, idProducto, idMercado, idUsuario, idUnidad, nuevoPrecio,
            nuevaTendencia != null ? nuevaTendencia : tendencia, fechaRegistro);
    }
}
