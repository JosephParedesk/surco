package com.surco.api.infraestructure.driver_adapters.jpa_repository.catalogo;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "mercado")
class MercadoData {

    @Id
    @Column(name = "id_mercado")
    private Long id;

    private String nombre;

    private String direccion;

    Long getId() {
        return id;
    }

    String getNombre() {
        return nombre;
    }

    String getDireccion() {
        return direccion;
    }
}
