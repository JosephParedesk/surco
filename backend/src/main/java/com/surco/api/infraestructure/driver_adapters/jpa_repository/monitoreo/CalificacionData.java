package com.surco.api.infraestructure.driver_adapters.jpa_repository.monitoreo;

import java.time.Instant;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "calificacion")
public class CalificacionData {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_calificacion")
    private Long id;

    private String funcionalidad;

    private int estrellas;

    private String comentario;

    private String dispositivo;

    @Column(name = "id_usuario")
    private Long idUsuario;

    private Instant fecha;

    protected CalificacionData() {
    }

    CalificacionData(String funcionalidad, int estrellas, String comentario, String dispositivo, Long idUsuario,
            Instant fecha) {
        this.funcionalidad = funcionalidad;
        this.estrellas = estrellas;
        this.comentario = comentario;
        this.dispositivo = dispositivo;
        this.idUsuario = idUsuario;
        this.fecha = fecha;
    }

    public Long getId() {
        return id;
    }

    public String getFuncionalidad() {
        return funcionalidad;
    }

    public int getEstrellas() {
        return estrellas;
    }

    public String getComentario() {
        return comentario;
    }

    public String getDispositivo() {
        return dispositivo;
    }

    public Long getIdUsuario() {
        return idUsuario;
    }

    public Instant getFecha() {
        return fecha;
    }
}
