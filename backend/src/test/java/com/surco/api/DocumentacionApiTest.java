package com.surco.api;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

/** La documentación OpenAPI se publica y describe los cuatro endpoints. */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
@DisplayName("Documentación OpenAPI")
class DocumentacionApiTest {

    @Autowired
    MockMvc mvc;

    @Test
    @DisplayName("se publica sin sesión y describe los endpoints de cuentas y precios")
    void publicaLaDocumentacion() throws Exception {
        mvc.perform(get("/v3/api-docs"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.info.title").value("API de Surco"))
            .andExpect(jsonPath("$.paths['/api/auth/registro'].post").exists())
            .andExpect(jsonPath("$.paths['/api/auth/login'].post").exists())
            .andExpect(jsonPath("$.paths['/api/precios'].get").exists())
            .andExpect(jsonPath("$.paths['/api/precios'].post.security[0].tokenDeSesion").exists())
            .andExpect(jsonPath("$.components.securitySchemes.tokenDeSesion.scheme").value("bearer"));
    }
}
