package com.surco.api;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

import com.jayway.jsonpath.JsonPath;

/** Pruebas de aceptación del catálogo compartido (HU-14). */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
@DisplayName("Catálogo de la comunidad")
class CatalogoApiTest {

    @Autowired
    MockMvc mvc;

    private String tokenDe(String nombre, String telefono) throws Exception {
        var body = mvc.perform(post("/api/auth/registro").contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"nombre": "%s", "telefono": "%s", "clave": "secreta1", "autorizaDatos": true}""".formatted(nombre, telefono)))
            .andExpect(status().isCreated())
            .andReturn().getResponse().getContentAsString();
        return JsonPath.read(body, "$.token");
    }

    private org.springframework.test.web.servlet.ResultActions crearProducto(String token, String json)
            throws Exception {
        return mvc.perform(post("/api/productos").header("Authorization", "Bearer " + token)
            .contentType(MediaType.APPLICATION_JSON).content(json));
    }

    @Test
    @DisplayName("cualquiera puede consultar el catálogo, sin sesión")
    void consultarCatalogo() throws Exception {
        mvc.perform(get("/api/catalogo"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.categorias.length()").value(6))
            .andExpect(jsonPath("$.unidades.length()").value(7))
            .andExpect(jsonPath("$.mercados.length()").value(5))
            .andExpect(jsonPath("$.productos[?(@.nombre == 'Papa')].emoji").value("🥔"))
            .andExpect(jsonPath("$.palabrasEmoji.mazorca").value("🌽"));
    }

    @Test
    @DisplayName("agregar un producto exige sesión")
    void agregarExigeSesion() throws Exception {
        mvc.perform(post("/api/productos").contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"nombre": "Uchuva", "categoriaId": 2, "unidadDefectoId": 3}"""))
            .andExpect(status().isUnauthorized());
    }

    @Test
    @DisplayName("un productor agrega un producto nuevo, con emoji sugerido, y queda en el catálogo")
    void agregarProductoNuevo() throws Exception {
        var token = tokenDe("Don Efraín", "3200000001");

        crearProducto(token, """
            {"nombre": "Papa criolla", "categoriaId": 1, "unidadDefectoId": 4}""")
            .andExpect(status().isCreated())
            .andExpect(jsonPath("$.nombre").value("Papa criolla"))
            .andExpect(jsonPath("$.emoji").value("🥔"))
            .andExpect(jsonPath("$.creadoPor").isNotEmpty());

        mvc.perform(get("/api/catalogo"))
            .andExpect(jsonPath("$.productos[?(@.nombre == 'Papa criolla')]").exists());
    }

    @Test
    @DisplayName("no se duplica un producto que ya existe escrito de otra forma")
    void noDuplica() throws Exception {
        var token = tokenDe("Don Jorge", "3200000002");

        var respuesta = crearProducto(token, """
            {"nombre": "PAPAS", "categoriaId": 1, "unidadDefectoId": 4}""")
            .andExpect(status().isCreated())
            .andReturn().getResponse().getContentAsString();

        assert JsonPath.read(respuesta, "$.id").equals(1);
        mvc.perform(get("/api/catalogo"))
            .andExpect(jsonPath("$.productos[?(@.nombre == 'PAPAS')]").doesNotExist());
    }

    @Test
    @DisplayName("rechaza nombres demasiado cortos con un mensaje en español")
    void rechazaNombreCorto() throws Exception {
        var token = tokenDe("Ana", "3200000003");

        crearProducto(token, """
            {"nombre": "aa", "categoriaId": 1, "unidadDefectoId": 4}""")
            .andExpect(status().isBadRequest())
            .andExpect(jsonPath("$.mensaje").value("Escriba el nombre del producto, con al menos 3 letras."));
    }
}
