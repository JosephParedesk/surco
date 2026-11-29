package com.surco.api.infraestructure.driver_adapters.jpa_repository.usuario;

import java.time.Clock;
import java.util.List;
import java.util.Optional;

import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

import com.surco.api.domain.model.usuario.AutorizacionDatos;
import com.surco.api.domain.model.usuario.CuentaAcceso;
import com.surco.api.domain.model.usuario.CuentaResumen;
import com.surco.api.domain.model.usuario.Usuario;
import com.surco.api.domain.model.usuario.gateways.RepositorioCuentaAcceso;
import com.surco.api.infraestructure.mapper.MapeadorUsuario;

import static com.surco.api.infraestructure.driver_adapters.jpa_repository.ValoresDeConsulta.conteo;
import static com.surco.api.infraestructure.driver_adapters.jpa_repository.ValoresDeConsulta.momento;
import static com.surco.api.infraestructure.driver_adapters.jpa_repository.ValoresDeConsulta.numero;
import static com.surco.api.infraestructure.driver_adapters.jpa_repository.ValoresDeConsulta.texto;

@Repository
class AdaptadorRepositorioCuentaAcceso implements RepositorioCuentaAcceso {

    private final UsuarioDataRepositorio usuarios;
    private final CuentaAccesoDataRepositorio cuentas;
    private final Clock reloj;

    AdaptadorRepositorioCuentaAcceso(UsuarioDataRepositorio usuarios, CuentaAccesoDataRepositorio cuentas, Clock reloj) {
        this.usuarios = usuarios;
        this.cuentas = cuentas;
        this.reloj = reloj;
    }

    @Override
    public boolean existeTelefono(String telefono) {
        return usuarios.existsByTelefono(telefono);
    }

    @Override
    @Transactional // usuario y cuenta se guardan juntos o no se guarda ninguno
    public CuentaAcceso crear(Usuario usuario, String claveHash, AutorizacionDatos autorizacion) {
        var usuarioData = usuarios.save(new UsuarioData(usuario.nombre(), usuario.telefono(),
            autorizacion.fecha(), autorizacion.version()));
        var cuentaData = cuentas.save(new CuentaAccesoData(usuarioData, claveHash, reloj.instant()));
        return MapeadorUsuario.aDominio(cuentaData);
    }

    @Override
    public Optional<CuentaAcceso> buscarPorTelefono(String telefono) {
        return cuentas.findByUsuarioTelefono(telefono).map(MapeadorUsuario::aDominio);
    }

    @Override
    public List<CuentaResumen> listar() {
        return cuentas.resumen().stream().map(AdaptadorRepositorioCuentaAcceso::cuentaDe).toList();
    }

    /** Una fila de {@link CuentaAccesoDataRepositorio#resumen()}, con las columnas en el orden de su SELECT. */
    private static CuentaResumen cuentaDe(Object[] fila) {
        var usuario = new Usuario(numero(fila[0]), texto(fila[1]), texto(fila[2]));
        var fechaCreacion = momento(fila[3]);
        var autorizoDatos = Boolean.TRUE.equals(fila[4]);
        var politicaVersion = texto(fila[5]);
        var esAdmin = Boolean.TRUE.equals(fila[6]);
        var precios = conteo(fila[7]);
        return new CuentaResumen(usuario, fechaCreacion, autorizoDatos, politicaVersion, esAdmin, precios);
    }

    @Override
    @Transactional
    public Optional<Usuario> cambiarClave(Long idUsuario, String claveHash) {
        return cuentas.findById(idUsuario)
            .map(cuenta -> {
                cuenta.cambiarClaveHash(claveHash);
                return MapeadorUsuario.aDominio(cuentas.save(cuenta)).usuario();
            });
    }
}
