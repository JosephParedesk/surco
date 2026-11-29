package com.surco.api.infraestructure.security;

import java.nio.charset.StandardCharsets;
import java.security.NoSuchAlgorithmException;
import java.util.List;

import javax.crypto.KeyGenerator;
import javax.crypto.SecretKey;
import javax.crypto.spec.SecretKeySpec;

import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.security.oauth2.jwt.NimbusJwtEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

/**
 * Consultar precios es libre (visitante); registrar un precio exige el token que se obtiene al
 * iniciar sesión. Tokens JWT firmados con HMAC-SHA256.
 */
@Configuration
class ConfiguracionSeguridad {

    @Bean
    SecurityFilterChain cadenaDeFiltros(HttpSecurity http) throws Exception {
        http
            .csrf(csrf -> csrf.disable()) // API sin cookies: el token va en el encabezado Authorization
            .cors(Customizer.withDefaults())
            .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .authorizeHttpRequests(auth -> auth
                .requestMatchers(HttpMethod.POST, "/api/auth/**").permitAll()
                .requestMatchers(HttpMethod.GET, "/api/precios", "/api/catalogo").permitAll()
                // Señal de vida: la consulta el keep-alive del alojamiento, sin sesión.
                .requestMatchers(HttpMethod.GET, "/api/salud").permitAll()
                // Monitoreo: la mayor parte del uso es de visitantes sin cuenta, así que exigir
                // sesión aquí dejaría por fuera justo lo que se quiere medir. Quién lo hizo lo
                // decide el servidor con el token cuando lo hay.
                .requestMatchers(HttpMethod.POST, "/api/eventos", "/api/calificaciones").permitAll()
                // Documentación de la API (Swagger): pública también en producción. Dice cómo se llama
                // a la API, no muestra datos, y cada ruta sigue exigiendo lo suyo.
                .requestMatchers(HttpMethod.GET, "/v3/api-docs/**", "/swagger-ui/**", "/swagger-ui.html").permitAll()
                .anyRequest().authenticated())
            .oauth2ResourceServer(oauth2 -> oauth2.jwt(Customizer.withDefaults()));
        return http.build();
    }

    /**
     * Quién puede llamar a la API desde un navegador.
     *
     * <p>Solo los orígenes declarados en {@code app.cors.origenes} (variable de entorno
     * {@code APP_CORS_ORIGENES}): por defecto, el tablero web corriendo en el computador. Dejarlo
     * abierto a cualquier origen permitía que una página cualquiera, abierta en el navegador
     * del productor, llamara a la API con su sesión.
     *
     * <p>El nombre del bean lo impone Spring Security: {@code http.cors(...)} busca uno llamado
     * exactamente "corsConfigurationSource". Con otro nombre el bean se crea pero nunca se usa y el
     * navegador bloquea al tablero web por CORS, aunque con curl la API responda bien.
     *
     * @param origenes direcciones exactas separadas por coma, por ejemplo
     *     {@code https://tablero.surco.co}
     */
    @Bean(name = "corsConfigurationSource")
    CorsConfigurationSource configuracionCors(@Value("${app.cors.origenes}") List<String> origenes) {
        var config = new CorsConfiguration();
        config.setAllowedOrigins(origenes);
        config.setAllowedMethods(List.of("GET", "POST", "PUT", "DELETE", "OPTIONS"));
        config.setAllowedHeaders(List.of("Authorization", "Content-Type"));
        var source = new UrlBasedCorsConfigurationSource();
        source.registerCorsConfiguration("/api/**", config);
        return source;
    }

    @Bean
    SecretKey claveJwt(@Value("${app.jwt.secreto:}") String secreto) throws NoSuchAlgorithmException {
        if (secreto.isBlank()) {
            LoggerFactory.getLogger(ConfiguracionSeguridad.class)
                .warn("APP_JWT_SECRETO no está definido: se usa una clave temporal; las sesiones se pierden al reiniciar.");
            return KeyGenerator.getInstance("HmacSHA256").generateKey();
        }
        if (secreto.length() < 32) {
            throw new IllegalStateException("APP_JWT_SECRETO debe tener al menos 32 caracteres.");
        }
        return new SecretKeySpec(secreto.getBytes(StandardCharsets.UTF_8), "HmacSHA256");
    }

    @Bean
    JwtEncoder codificadorJwt(SecretKey claveJwt) {
        return NimbusJwtEncoder.withSecretKey(claveJwt).build();
    }

    @Bean
    JwtDecoder decodificadorJwt(SecretKey claveJwt) {
        return NimbusJwtDecoder.withSecretKey(claveJwt).build();
    }
}
