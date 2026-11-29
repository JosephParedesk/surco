package com.surco.api.infraestructure.security;

import java.time.Duration;
import java.time.Instant;

import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.stereotype.Component;

import com.surco.api.domain.model.usuario.Usuario;
import com.surco.api.domain.model.usuario.gateways.GeneradorToken;

@Component
class GeneradorTokenJwt implements GeneradorToken {

    // Los productores no deberían tener que iniciar sesión cada día en el mercado.
    static final Duration DURACION = Duration.ofDays(30);

    private final JwtEncoder codificadorJwt;

    GeneradorTokenJwt(JwtEncoder codificadorJwt) {
        this.codificadorJwt = codificadorJwt;
    }

    @Override
    public String generar(Usuario usuario) {
        var ahora = Instant.now();
        var claims = JwtClaimsSet.builder()
            .subject(usuario.id().toString())
            .claim("nombre", usuario.nombre())
            .issuedAt(ahora)
            .expiresAt(ahora.plus(DURACION))
            .build();
        return codificadorJwt.encode(JwtEncoderParameters.from(claims)).getTokenValue();
    }
}
