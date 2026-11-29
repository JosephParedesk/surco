package com.surco.api.domain.usecase.catalogo;

import com.surco.api.domain.model.catalogo.Catalogo;
import com.surco.api.domain.model.catalogo.gateways.RepositorioCatalogo;

/** HU-14: la app pide el catálogo al servidor en vez de tenerlo fijo en el código. */
public class CasoUsoConsultarCatalogo {

    private final RepositorioCatalogo catalogo;

    public CasoUsoConsultarCatalogo(RepositorioCatalogo catalogo) {
        this.catalogo = catalogo;
    }

    /**
     * @return categorías, unidades, mercados, productos y las palabras para sugerir emojis
     */
    public Catalogo ejecutar() {
        return catalogo.consultar();
    }
}
