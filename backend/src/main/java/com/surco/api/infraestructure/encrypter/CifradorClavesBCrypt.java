package com.surco.api.infraestructure.cifrador;

import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.stereotype.Component;

import com.surco.api.domain.model.usuario.gateways.CifradorClaves;

@Component
class CifradorClavesBCrypt implements CifradorClaves {

    private final BCryptPasswordEncoder bcrypt = new BCryptPasswordEncoder();

    @Override
    public String encriptar(String clave) {
        return bcrypt.encode(clave);
    }

    @Override
    public boolean coincide(String clave, String claveHash) {
        return bcrypt.matches(clave, claveHash);
    }
}
