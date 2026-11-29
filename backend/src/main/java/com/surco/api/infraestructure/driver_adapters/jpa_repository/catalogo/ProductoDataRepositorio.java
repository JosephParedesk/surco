package com.surco.api.infraestructure.driver_adapters.jpa_repository.catalogo;

import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;

interface ProductoDataRepositorio extends JpaRepository<ProductoData, Long> {

    Optional<ProductoData> findByNombreNormalizado(String nombreNormalizado);
}
