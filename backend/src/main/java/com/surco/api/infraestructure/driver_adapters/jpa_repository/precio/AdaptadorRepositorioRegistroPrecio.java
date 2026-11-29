package com.surco.api.infraestructure.driver_adapters.jpa_repository.precio;

import java.util.List;
import java.util.Optional;

import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.Limit;
import org.springframework.stereotype.Repository;

import com.surco.api.domain.model.precio.RegistroPrecio;
import com.surco.api.domain.model.precio.gateways.RepositorioRegistroPrecio;
import com.surco.api.infraestructure.mapper.MapeadorRegistroPrecio;

@Repository
class AdaptadorRepositorioRegistroPrecio implements RepositorioRegistroPrecio {

    private final RegistroPrecioDataRepositorio registros;

    AdaptadorRepositorioRegistroPrecio(RegistroPrecioDataRepositorio registros) {
        this.registros = registros;
    }

    @Override
    public RegistroPrecio guardar(RegistroPrecio registro, String claveEnvio) {
        try {
            return MapeadorRegistroPrecio.aDominio(registros.save(MapeadorRegistroPrecio.aData(registro, claveEnvio)));
        } catch (DataIntegrityViolationException e) {
            // Dos envíos del mismo precio llegaron casi a la vez y el otro alcanzó a guardarse primero.
            if (claveEnvio == null) {
                throw e;
            }
            return porClaveEnvio(registro.idUsuario(), claveEnvio).orElseThrow(() -> e);
        }
    }

    @Override
    public Optional<RegistroPrecio> porClaveEnvio(Long idUsuario, String claveEnvio) {
        return registros.findByIdUsuarioAndClaveEnvio(idUsuario, claveEnvio).map(MapeadorRegistroPrecio::aDominio);
    }

    @Override
    public Optional<RegistroPrecio> ultimo(Long idProducto, Long idMercado, Long idUnidad) {
        return registros
            .findFirstByIdProductoAndIdMercadoAndIdUnidadOrderByFechaRegistroDescIdDesc(idProducto, idMercado, idUnidad)
            .map(MapeadorRegistroPrecio::aDominio);
    }

    @Override
    public Optional<RegistroPrecio> porId(Long id) {
        return registros.findById(id).map(MapeadorRegistroPrecio::aDominio);
    }

    @Override
    public void eliminar(Long id) {
        registros.deleteById(id);
    }

    @Override
    public List<RegistroPrecio> ultimos(int maximo) {
        return registros.findAllByOrderByFechaRegistroDescIdDesc(Limit.of(maximo)).stream()
            .map(MapeadorRegistroPrecio::aDominio)
            .toList();
    }

    @Override
    public List<RegistroPrecio> ultimosDeProducto(Long idProducto, int maximo) {
        return registros.findByIdProductoOrderByFechaRegistroDescIdDesc(idProducto, Limit.of(maximo)).stream()
            .map(MapeadorRegistroPrecio::aDominio)
            .toList();
    }
}
