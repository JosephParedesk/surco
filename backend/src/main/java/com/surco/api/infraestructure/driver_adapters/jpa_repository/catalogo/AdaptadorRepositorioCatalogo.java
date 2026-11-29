package com.surco.api.infraestructure.driver_adapters.jpa_repository.catalogo;

import java.time.Instant;
import java.util.Optional;
import java.util.stream.Collectors;

import org.springframework.stereotype.Repository;

import com.surco.api.domain.model.catalogo.Catalogo;
import com.surco.api.domain.model.catalogo.Categoria;
import com.surco.api.domain.model.catalogo.Mercado;
import com.surco.api.domain.model.catalogo.Producto;
import com.surco.api.domain.model.catalogo.Unidad;
import com.surco.api.domain.model.catalogo.gateways.RepositorioCatalogo;

@Repository
class AdaptadorRepositorioCatalogo implements RepositorioCatalogo {

    private final CategoriaDataRepositorio categorias;
    private final UnidadDataRepositorio unidades;
    private final MercadoDataRepositorio mercados;
    private final ProductoDataRepositorio productos;
    private final PalabraEmojiDataRepositorio palabras;

    AdaptadorRepositorioCatalogo(CategoriaDataRepositorio categorias, UnidadDataRepositorio unidades,
            MercadoDataRepositorio mercados, ProductoDataRepositorio productos,
            PalabraEmojiDataRepositorio palabras) {
        this.categorias = categorias;
        this.unidades = unidades;
        this.mercados = mercados;
        this.productos = productos;
        this.palabras = palabras;
    }

    @Override
    public Catalogo consultar() {
        return new Catalogo(
            categorias.findAll().stream().map(c -> new Categoria(c.getId(), c.getNombre(), c.getEmoji())).toList(),
            unidades.findAll().stream()
                .map(u -> new Unidad(u.getId(), u.getNombreSingular(), u.getNombrePlural())).toList(),
            mercados.findAll().stream().map(m -> new Mercado(m.getId(), m.getNombre(), m.getDireccion())).toList(),
            productos.findAll().stream().map(AdaptadorRepositorioCatalogo::aDominio).toList(),
            palabras.findAll().stream()
                .collect(Collectors.toMap(PalabraEmojiData::getPalabra, PalabraEmojiData::getEmoji)));
    }

    @Override
    public Optional<Producto> buscarProductoPorNombreNormalizado(String nombreNormalizado) {
        return productos.findByNombreNormalizado(nombreNormalizado).map(AdaptadorRepositorioCatalogo::aDominio);
    }

    @Override
    public Producto guardarProducto(Producto producto) {
        var guardado = productos.save(new ProductoData(producto.nombre(), producto.nombreNormalizado(),
            producto.emoji(), producto.idCategoria(), producto.idUnidadDefecto(), producto.creadoPor(),
            Instant.now()));
        return aDominio(guardado);
    }

    @Override
    public Optional<String> emojiDeCategoria(Long idCategoria) {
        return categorias.findById(idCategoria).map(CategoriaData::getEmoji);
    }

    private static Producto aDominio(ProductoData data) {
        return new Producto(data.getId(), data.getNombre(), data.getNombreNormalizado(), data.getEmoji(),
            data.getIdCategoria(), data.getIdUnidadDefecto(), data.getCreadoPor());
    }
}
