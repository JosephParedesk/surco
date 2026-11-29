package com.surco.api.domain.model.usuario.gateways;

import java.util.List;
import java.util.Optional;

import com.surco.api.domain.model.usuario.AutorizacionDatos;
import com.surco.api.domain.model.usuario.CuentaAcceso;
import com.surco.api.domain.model.usuario.CuentaResumen;
import com.surco.api.domain.model.usuario.Usuario;

public interface RepositorioCuentaAcceso {

    /**
     * @param telefono celular a consultar
     * @return true si ya hay una cuenta con ese celular
     */
    boolean existeTelefono(String telefono);

    /**
     * Guarda el usuario y su cuenta de acceso en una sola transacción.
     *
     * @param usuario productor sin id (lo asigna la base de datos)
     * @param claveHash contraseña ya cifrada; nunca la clave en texto plano
     * @param autorizacion constancia del tratamiento de datos personales (HU-09)
     * @return la cuenta creada, con el usuario ya identificado
     */
    CuentaAcceso crear(Usuario usuario, String claveHash, AutorizacionDatos autorizacion);

    /**
     * @param telefono celular con el que se creó la cuenta
     * @return la cuenta con su hash de clave, o vacío si ese celular no está registrado
     */
    Optional<CuentaAcceso> buscarPorTelefono(String telefono);

    /** Todas las cuentas, de la más reciente a la más antigua, para el panel de administración. */
    List<CuentaResumen> listar();

    /**
     * Cambia la contraseña de una cuenta.
     *
     * @param claveHash contraseña ya cifrada; nunca la clave en texto plano
     * @return el dueño de la cuenta, o vacío si esa cuenta no existe
     */
    Optional<Usuario> cambiarClave(Long idUsuario, String claveHash);
}
