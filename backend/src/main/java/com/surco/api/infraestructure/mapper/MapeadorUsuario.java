package com.surco.api.infraestructure.mapper;

import com.surco.api.domain.model.usuario.CuentaAcceso;
import com.surco.api.domain.model.usuario.Usuario;
import com.surco.api.infraestructure.driver_adapters.jpa_repository.usuario.CuentaAccesoData;
import com.surco.api.infraestructure.driver_adapters.jpa_repository.usuario.UsuarioData;

/** Convierte entidades JPA en modelos del dominio. */
public final class MapeadorUsuario {

    private MapeadorUsuario() {
    }

    public static Usuario aDominio(UsuarioData data) {
        return new Usuario(data.getId(), data.getNombre(), data.getTelefono());
    }

    public static CuentaAcceso aDominio(CuentaAccesoData data) {
        return new CuentaAcceso(aDominio(data.getUsuario()), data.getClaveHash(), data.getFechaCreacion());
    }
}
