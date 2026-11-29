package com.surco.api.infraestructure.mapper;

import com.surco.api.domain.model.precio.RegistroPrecio;
import com.surco.api.infraestructure.driver_adapters.jpa_repository.precio.RegistroPrecioData;

/** Convierte entre la entidad JPA y el modelo del dominio. */
public final class MapeadorRegistroPrecio {

    private MapeadorRegistroPrecio() {
    }

    public static RegistroPrecio aDominio(RegistroPrecioData data) {
        return new RegistroPrecio(data.getId(), data.getIdProducto(), data.getIdMercado(), data.getIdUsuario(),
            data.getIdUnidad(), data.getPrecio(), data.getTendencia(), data.getFechaRegistro());
    }

    /** El id va siempre: sin él, corregir un precio (HU-15) guardaba uno nuevo y dejaba el viejo. */
    public static RegistroPrecioData aData(RegistroPrecio registro, String claveEnvio) {
        return new RegistroPrecioData(registro.id(), registro.idProducto(), registro.idMercado(), registro.idUsuario(),
            registro.idUnidad(), registro.precio(), registro.tendencia(), registro.fechaRegistro(), claveEnvio);
    }
}
