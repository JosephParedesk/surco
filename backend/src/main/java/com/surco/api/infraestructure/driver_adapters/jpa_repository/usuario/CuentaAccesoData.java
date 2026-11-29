package com.surco.api.infraestructure.driver_adapters.jpa_repository.usuario;

import java.time.Instant;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.MapsId;
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;

@Entity
@Table(name = "cuenta_acceso")
public class CuentaAccesoData {

    @Id
    @Column(name = "id_usuario")
    private Long idUsuario;

    @MapsId
    @OneToOne
    @JoinColumn(name = "id_usuario")
    private UsuarioData usuario;

    @Column(name = "clave_hash")
    private String claveHash;

    @Column(name = "fecha_creacion")
    private Instant fechaCreacion;

    protected CuentaAccesoData() {
    }

    public CuentaAccesoData(UsuarioData usuario, String claveHash, Instant fechaCreacion) {
        this.usuario = usuario;
        this.claveHash = claveHash;
        this.fechaCreacion = fechaCreacion;
    }

    public UsuarioData getUsuario() {
        return usuario;
    }

    public String getClaveHash() {
        return claveHash;
    }

    public Instant getFechaCreacion() {
        return fechaCreacion;
    }

    /** Para restablecer la contraseña. Llega ya cifrada; nunca en texto plano. */
    public void cambiarClaveHash(String claveHash) {
        this.claveHash = claveHash;
    }
}
