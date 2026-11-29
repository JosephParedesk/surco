package com.surco.api.domain.model.usuario.gateways;

import com.surco.api.domain.model.usuario.Usuario;

public interface GeneradorToken {

    /**
     * @param usuario productor que acaba de autenticarse
     * @return token de sesión que la API exige para registrar precios
     */
    String generar(Usuario usuario);
}
