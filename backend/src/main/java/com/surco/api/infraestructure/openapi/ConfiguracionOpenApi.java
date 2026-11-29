package com.surco.api.infraestructure.openapi;

import io.swagger.v3.oas.models.Components;
import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.info.Contact;
import io.swagger.v3.oas.models.info.Info;
import io.swagger.v3.oas.models.security.SecurityScheme;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * Documentación viva de la API (OpenAPI 3). Se genera desde el código, así que no se desactualiza.
 *
 * <ul>
 *   <li>Página para probar los endpoints: <code>http://localhost:8081/swagger-ui.html</code></li>
 *   <li>Documento JSON para adjuntar al manual técnico: <code>http://localhost:8081/v3/api-docs</code></li>
 * </ul>
 */
@Configuration
public class ConfiguracionOpenApi {

    /** Nombre del esquema de seguridad que usan los endpoints protegidos. */
    public static final String TOKEN = "tokenDeSesion";

    /**
     * Describe la API completa: datos generales y la forma de autenticarse.
     *
     * @return el documento OpenAPI que publica la aplicación
     */
    @Bean
    OpenAPI documentacionSurco() {
        return new OpenAPI()
            .info(new Info()
                .title("API de Surco")
                .version("1.1.0")
                .description("""
                    Registro y consulta comunitaria de precios agropecuarios en los mercados de Valle Alto.

                    Consultar precios es libre. Para registrar un precio hay que crear una cuenta o iniciar sesión \
                    y enviar el token en el encabezado Authorization.""")
                .contact(new Contact()
                    .name("Ana María Mendoza Moreno y Joseph Alejandro Paredes Gaitán")))
            .components(new Components().addSecuritySchemes(TOKEN, new SecurityScheme()
                .type(SecurityScheme.Type.HTTP)
                .scheme("bearer")
                .bearerFormat("JWT")
                .description("Token que devuelven /api/auth/login y /api/auth/registro.")));
    }
}
