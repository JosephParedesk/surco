package com.surco.api.infraestructure.driver_adapters.jpa_repository.monitoreo;

import java.time.Instant;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "evento_uso")
public class EventoUsoData {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_evento")
    private Long id;

    private String tipo;

    private String origen;

    private String dispositivo;

    @Column(name = "id_usuario")
    private Long idUsuario;

    @Column(name = "id_producto")
    private Long idProducto;

    @Column(name = "id_mercado")
    private Long idMercado;

    private String detalle;

    private Instant fecha;

    protected EventoUsoData() {
    }

    EventoUsoData(String tipo, String origen, String dispositivo, Long idUsuario, Long idProducto, Long idMercado,
            String detalle, Instant fecha) {
        this.tipo = tipo;
        this.origen = origen;
        this.dispositivo = dispositivo;
        this.idUsuario = idUsuario;
        this.idProducto = idProducto;
        this.idMercado = idMercado;
        this.detalle = detalle;
        this.fecha = fecha;
    }

    public Long getId() {
        return id;
    }
}
