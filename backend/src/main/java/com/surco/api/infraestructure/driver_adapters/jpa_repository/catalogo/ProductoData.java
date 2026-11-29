package com.surco.api.infraestructure.driver_adapters.jpa_repository.catalogo;

import java.time.Instant;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "producto")
class ProductoData {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_producto")
    private Long id;

    private String nombre;

    @Column(name = "nombre_normalizado")
    private String nombreNormalizado;

    private String emoji;

    @Column(name = "id_categoria")
    private Long idCategoria;

    @Column(name = "id_unidad_defecto")
    private Long idUnidadDefecto;

    @Column(name = "creado_por")
    private Long creadoPor;

    @Column(name = "fecha_creacion")
    private Instant fechaCreacion;

    protected ProductoData() {
    }

    ProductoData(String nombre, String nombreNormalizado, String emoji, Long idCategoria, Long idUnidadDefecto,
            Long creadoPor, Instant fechaCreacion) {
        this.nombre = nombre;
        this.nombreNormalizado = nombreNormalizado;
        this.emoji = emoji;
        this.idCategoria = idCategoria;
        this.idUnidadDefecto = idUnidadDefecto;
        this.creadoPor = creadoPor;
        this.fechaCreacion = fechaCreacion;
    }

    Long getId() {
        return id;
    }

    String getNombre() {
        return nombre;
    }

    String getNombreNormalizado() {
        return nombreNormalizado;
    }

    String getEmoji() {
        return emoji;
    }

    Long getIdCategoria() {
        return idCategoria;
    }

    Long getIdUnidadDefecto() {
        return idUnidadDefecto;
    }

    Long getCreadoPor() {
        return creadoPor;
    }
}
