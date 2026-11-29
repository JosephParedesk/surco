package com.surco.api.infraestructure.driver_adapters.jpa_repository.usuario;

import java.time.Instant;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "usuario")
public class UsuarioData {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_usuario")
    private Long id;

    private String nombre;

    private String telefono;

    /** HU-09: constancia de la autorización de tratamiento de datos personales. */
    @Column(name = "autorizacion_datos")
    private boolean autorizacionDatos;

    @Column(name = "fecha_autorizacion")
    private Instant fechaAutorizacion;

    @Column(name = "politica_version")
    private String politicaVersion;

    /** Si entra al panel de monitoreo. Se marca a mano con un UPDATE; no hay pantalla para darlo. */
    @Column(name = "es_admin")
    private boolean esAdmin;

    protected UsuarioData() {
    }

    public UsuarioData(String nombre, String telefono, Instant fechaAutorizacion, String politicaVersion) {
        this.nombre = nombre;
        this.telefono = telefono;
        this.autorizacionDatos = true;
        this.fechaAutorizacion = fechaAutorizacion;
        this.politicaVersion = politicaVersion;
    }

    public Long getId() {
        return id;
    }

    public String getNombre() {
        return nombre;
    }

    public String getTelefono() {
        return telefono;
    }

    public boolean isAutorizacionDatos() {
        return autorizacionDatos;
    }

    public Instant getFechaAutorizacion() {
        return fechaAutorizacion;
    }

    public String getPoliticaVersion() {
        return politicaVersion;
    }

    public boolean isEsAdmin() {
        return esAdmin;
    }
}
