package com.surco.api.infraestructure.driver_adapters.jpa_repository.usuario;

import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

import org.springframework.stereotype.Repository;

import com.surco.api.domain.model.usuario.gateways.RepositorioUsuario;

@Repository
class AdaptadorRepositorioUsuario implements RepositorioUsuario {

    private final UsuarioDataRepositorio usuarios;

    AdaptadorRepositorioUsuario(UsuarioDataRepositorio usuarios) {
        this.usuarios = usuarios;
    }

    @Override
    public Map<Long, String> nombresPorId(Set<Long> ids) {
        return usuarios.findAllById(ids).stream().collect(Collectors.toMap(UsuarioData::getId, UsuarioData::getNombre));
    }

    @Override
    public boolean esAdmin(Long idUsuario) {
        return idUsuario != null && usuarios.findById(idUsuario).map(UsuarioData::isEsAdmin).orElse(false);
    }
}
