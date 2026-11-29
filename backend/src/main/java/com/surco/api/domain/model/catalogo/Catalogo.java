package com.surco.api.domain.model.catalogo;

import java.util.List;
import java.util.Map;

/**
 * Todo lo que la app necesita para mostrar y registrar precios.
 *
 * @param categorias categorías de productos
 * @param unidades unidades de venta
 * @param mercados mercados de Valle Alto
 * @param productos productos, incluidos los que agregó la comunidad
 * @param palabrasEmoji palabras conocidas y su emoji, para que la app sugiera igual que el servidor
 */
public record Catalogo(List<Categoria> categorias, List<Unidad> unidades, List<Mercado> mercados,
        List<Producto> productos, Map<String, String> palabrasEmoji) {
}
