package com.surco.api.infraestructure.driver_adapters.jpa_repository.precio;

import java.time.Instant;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import com.surco.api.domain.model.precio.Tendencia;

@Entity
@Table(name = "registro_precio")
public class RegistroPrecioData {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_registro")
    private Long id;

    @Column(name = "id_producto")
    private Long idProducto;

    @Column(name = "id_mercado")
    private Long idMercado;

    @Column(name = "id_usuario")
    private Long idUsuario;

    @Column(name = "id_unidad")
    private Long idUnidad;

    private Integer precio;

    @Enumerated(EnumType.STRING)
    private Tendencia tendencia;

    @Column(name = "fecha_registro")
    private Instant fechaRegistro;

    /** Se escribe solo al crear el precio: corregirlo después (HU-15) no le borra la clave. */
    @Column(name = "clave_envio", updatable = false)
    private String claveEnvio;

    protected RegistroPrecioData() {
    }

    /** Con {@code id} null es un precio nuevo; con id, JPA reemplaza el que ya existe (corregir, HU-15). */
    public RegistroPrecioData(Long id, Long idProducto, Long idMercado, Long idUsuario, Long idUnidad, Integer precio,
            Tendencia tendencia, Instant fechaRegistro, String claveEnvio) {
        this.id = id;
        this.claveEnvio = claveEnvio;
        this.idProducto = idProducto;
        this.idMercado = idMercado;
        this.idUsuario = idUsuario;
        this.idUnidad = idUnidad;
        this.precio = precio;
        this.tendencia = tendencia;
        this.fechaRegistro = fechaRegistro;
    }

    public Long getId() {
        return id;
    }

    public Long getIdProducto() {
        return idProducto;
    }

    public Long getIdMercado() {
        return idMercado;
    }

    public Long getIdUsuario() {
        return idUsuario;
    }

    public Long getIdUnidad() {
        return idUnidad;
    }

    public Integer getPrecio() {
        return precio;
    }

    public Tendencia getTendencia() {
        return tendencia;
    }

    public Instant getFechaRegistro() {
        return fechaRegistro;
    }

    public String getClaveEnvio() {
        return claveEnvio;
    }
}
