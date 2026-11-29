package com.surco.api.infraestructure.driver_adapters.jpa_repository.catalogo;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "unidad")
class UnidadData {

    @Id
    @Column(name = "id_unidad")
    private Long id;

    @Column(name = "nombre_singular")
    private String nombreSingular;

    @Column(name = "nombre_plural")
    private String nombrePlural;

    Long getId() {
        return id;
    }

    String getNombreSingular() {
        return nombreSingular;
    }

    String getNombrePlural() {
        return nombrePlural;
    }
}
