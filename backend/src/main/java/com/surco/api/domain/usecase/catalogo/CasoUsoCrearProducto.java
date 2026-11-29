package com.surco.api.domain.usecase.catalogo;

import com.surco.api.domain.model.catalogo.NormalizadorTexto;
import com.surco.api.domain.model.catalogo.Producto;
import com.surco.api.domain.model.catalogo.SugeridorEmoji;
import com.surco.api.domain.model.catalogo.gateways.RepositorioCatalogo;
import com.surco.api.domain.model.exception.ReglaNegocioException;
import com.surco.api.domain.model.usuario.Usuario;

/**
 * HU-14: cualquier productor con cuenta puede agregar un producto que no esté en la lista.
 *
 * <p>Para que el catálogo no se llene de duplicados, el nombre se normaliza (sin tildes, en minúscula
 * y en singular) y, si ya existe un producto con ese nombre, se devuelve el que ya estaba en vez de
 * crear otro. Así "papas", "Papa" y "PAPA" son siempre el mismo producto.
 */
public class CasoUsoCrearProducto {

    /** Mínimo de letras del nombre normalizado, para evitar registros como "aa". */
    private static final int LARGO_MINIMO = 3;

    /** Emoji de un producto cuando ni el nombre ni la categoría sugieren otro. */
    private static final String EMOJI_POR_DEFECTO = "🌱";

    private final RepositorioCatalogo catalogo;

    public CasoUsoCrearProducto(RepositorioCatalogo catalogo) {
        this.catalogo = catalogo;
    }

    /**
     * Crea el producto, o devuelve el existente si ya hay uno con el mismo nombre normalizado.
     *
     * @param nombre nombre escrito por el productor
     * @param idCategoria categoría elegida
     * @param idUnidadDefecto unidad en que suele venderse
     * @param emoji emoji elegido por el productor; si es null se sugiere a partir del nombre
     * @param autor productor autenticado que lo agrega, tomado del token
     * @return el producto del catálogo, nuevo o el que ya existía
     * @throws ReglaNegocioException si el nombre no tiene al menos {@value #LARGO_MINIMO} letras
     */
    public Producto ejecutar(String nombre, Long idCategoria, Long idUnidadDefecto, String emoji, Usuario autor) {
        var normalizado = NormalizadorTexto.normalizar(nombre);
        if (normalizado.replace(" ", "").length() < LARGO_MINIMO) {
            throw new ReglaNegocioException(ReglaNegocioException.Tipo.NOMBRE_PRODUCTO_INVALIDO);
        }

        var existente = catalogo.buscarProductoPorNombreNormalizado(normalizado);
        if (existente.isPresent()) {
            return existente.get();
        }

        var emojiFinal = emoji != null && !emoji.isBlank()
            ? emoji
            : SugeridorEmoji.sugerir(nombre, catalogo.consultar().palabrasEmoji(),
                catalogo.emojiDeCategoria(idCategoria).orElse(EMOJI_POR_DEFECTO));

        return catalogo.guardarProducto(new Producto(null, nombre.trim(), normalizado, emojiFinal, idCategoria,
            idUnidadDefecto, autor.id()));
    }
}
