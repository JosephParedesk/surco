package com.surco.api.infraestructure.driver_adapters.jpa_repository.catalogo;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "categoria")
class CategoriaData {

    @Id
    @Column(name = "id_categoria")
    private Long id;

    private String nombre;

    private String emoji;

    Long getId() {
        return id;
    }

    String getNombre() {
        return nombre;
    }

    String getEmoji() {
        return emoji;
    }
}
