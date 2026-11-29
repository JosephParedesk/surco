package com.surco.api.domain.model.catalogo.gateways;

import java.util.Optional;

import com.surco.api.domain.model.catalogo.Catalogo;
import com.surco.api.domain.model.catalogo.Producto;

public interface RepositorioCatalogo {

    /**
     * @return categorías, unidades, mercados, productos y palabras para sugerir emojis
     */
    Catalogo consultar();

    /**
     * @param nombreNormalizado nombre comparable, sin tildes y en singular
     * @return el producto que ya existe con ese nombre, si lo hay
     */
    Optional<Producto> buscarProductoPorNombreNormalizado(String nombreNormalizado);

    /**
     * @param producto producto nuevo, sin id
     * @return el producto guardado con su id
     */
    Producto guardarProducto(Producto producto);

    /**
     * @param idCategoria categoría consultada
     * @return el emoji de esa categoría, o vacío si la categoría no existe
     */
    Optional<String> emojiDeCategoria(Long idCategoria);
}
