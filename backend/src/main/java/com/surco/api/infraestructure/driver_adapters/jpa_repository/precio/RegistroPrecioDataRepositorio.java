package com.surco.api.infraestructure.driver_adapters.jpa_repository.precio;

import java.util.List;
import java.util.Optional;

import org.springframework.data.domain.Limit;
import org.springframework.data.jpa.repository.JpaRepository;

interface RegistroPrecioDataRepositorio extends JpaRepository<RegistroPrecioData, Long> {

    List<RegistroPrecioData> findAllByOrderByFechaRegistroDescIdDesc(Limit limit);

    List<RegistroPrecioData> findByIdProductoOrderByFechaRegistroDescIdDesc(Long idProducto, Limit limit);

    Optional<RegistroPrecioData> findFirstByIdProductoAndIdMercadoAndIdUnidadOrderByFechaRegistroDescIdDesc(
            Long idProducto, Long idMercado, Long idUnidad);

    Optional<RegistroPrecioData> findByIdUsuarioAndClaveEnvio(Long idUsuario, String claveEnvio);
}
