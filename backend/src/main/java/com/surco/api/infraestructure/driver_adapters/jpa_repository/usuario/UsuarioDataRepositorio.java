package com.surco.api.infraestructure.driver_adapters.jpa_repository.usuario;

import org.springframework.data.jpa.repository.JpaRepository;

interface UsuarioDataRepositorio extends JpaRepository<UsuarioData, Long> {

    boolean existsByTelefono(String telefono);
}
