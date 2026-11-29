package com.surco.api;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

import com.jayway.jsonpath.JsonPath;

/**
 * Las opciones del panel de administración: crear cuentas, listarlas, restablecer contraseñas y
 * borrar un precio equivocado de cualquier persona.
 *
 * <p>En el piloto el registro abierto está cerrado y las cuentas las crea el equipo. Aquí se deja
 * abierto por el perfil de pruebas, solo para poder armar el escenario sin un administrador.
 */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
@DisplayName("Panel de administración")
class IntegracionAdminTest {

    @Autowired
    MockMvc mvc;

    @Autowired
    JdbcTemplate jdbc;

    private String registrar(String nombre, String telefono) throws Exception {
        var body = mvc.perform(post("/api/auth/registro").contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"nombre": "%s", "telefono": "%s", "clave": "secreta1", "autorizaDatos": true}"""
                    .formatted(nombre, telefono)))
            .andExpect(status().isCreated())
            .andReturn().getResponse().getContentAsString();
        return JsonPath.read(body, "$.token");
    }

    private String admin(String nombre, String telefono) throws Exception {
        var token = registrar(nombre, telefono);
        jdbc.update("UPDATE usuario SET es_admin = TRUE WHERE telefono = ?", telefono);
        return token;
    }

    private String nuevaCuenta(String nombre, String telefono, boolean firmo) {
        return """
            {"nombre": "%s", "telefono": "%s", "clave": "secreta1", "autorizacionFirmada": %s}"""
            .formatted(nombre, telefono, firmo);
    }

    @Test
    @DisplayName("el equipo crea la cuenta de un productor")
    void elAdminCreaUnaCuenta() throws Exception {
        var token = admin("Joseph", "3120000001");

        mvc.perform(post("/api/admin/cuentas").header("Authorization", "Bearer " + token)
                .contentType(MediaType.APPLICATION_JSON)
                .content(nuevaCuenta("Doña Rosa", "3120000002", true)))
            .andExpect(status().isCreated())
            .andExpect(jsonPath("$.nombre").value("Doña Rosa"))
            .andExpect(jsonPath("$.telefono").value("3120000002"))
            // Lo que quedó guardado, no valores puestos a mano en el controlador.
            .andExpect(jsonPath("$.politicaVersion").value("2026-10"))
            .andExpect(jsonPath("$.fechaCreacion").isNotEmpty())
            .andExpect(jsonPath("$.precios").value(0));

        // Y esa persona ya puede entrar con la contraseña que le pusieron.
        mvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"telefono": "3120000002", "clave": "secreta1"}"""))
            .andExpect(status().isOk());
    }

    @Test
    @DisplayName("una cuenta de productor normal no puede crear cuentas")
    void unProductorNoCreaCuentas() throws Exception {
        var token = registrar("Efraín", "3120000003");

        mvc.perform(post("/api/admin/cuentas").header("Authorization", "Bearer " + token)
                .contentType(MediaType.APPLICATION_JSON)
                .content(nuevaCuenta("Colado", "3120000004", true)))
            .andExpect(status().isForbidden())
            .andExpect(jsonPath("$.mensaje").value("Esta sección es solo para administradores."));
    }

    @Test
    @DisplayName("sin la autorización firmada no se crea la cuenta")
    void sinAutorizacionFirmadaNoHayCuenta() throws Exception {
        var token = admin("Ana", "3120000005");

        mvc.perform(post("/api/admin/cuentas").header("Authorization", "Bearer " + token)
                .contentType(MediaType.APPLICATION_JSON)
                .content(nuevaCuenta("Sin firma", "3120000006", false)))
            .andExpect(status().isBadRequest())
            .andExpect(jsonPath("$.mensaje")
                .value("Debe autorizar el tratamiento de sus datos para crear la cuenta."));
    }

    @Test
    @DisplayName("la lista de cuentas sirve de registro de la autorización de datos")
    void listaDeCuentas() throws Exception {
        var token = admin("Admin lista", "3120000007");

        mvc.perform(get("/api/admin/cuentas").header("Authorization", "Bearer " + token))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$[?(@.telefono == '3120000007')].autorizoDatos").value(true))
            .andExpect(jsonPath("$[?(@.telefono == '3120000007')].esAdmin").value(true))
            .andExpect(jsonPath("$[?(@.telefono == '3120000007')].precios").value(0));
    }

    @Test
    @DisplayName("un productor no ve la lista de cuentas")
    void unProductorNoVeLaLista() throws Exception {
        var token = registrar("Curioso", "3120000008");

        mvc.perform(get("/api/admin/cuentas").header("Authorization", "Bearer " + token))
            .andExpect(status().isForbidden());
    }

    @Test
    @DisplayName("el equipo le pone contraseña nueva a quien la olvidó, y eso desbloquea su celular")
    void restablecerLaClave() throws Exception {
        var tokenAdmin = admin("Admin clave", "3120000009");
        registrar("Olvidadiza", "3120000010");
        var id = jdbc.queryForObject("SELECT id_usuario FROM usuario WHERE telefono = ?", Long.class,
            "3120000010");
        // De tanto probar, el celular quedó bloqueado.
        for (var i = 0; i < 5; i++) {
            mvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"telefono": "3120000010", "clave": "otra-vez-mal"}"""));
        }

        // El celular a desbloquear sale de la cuenta guardada, no de la petición.
        mvc.perform(put("/api/admin/cuentas/{id}/clave", id)
                .header("Authorization", "Bearer " + tokenAdmin)
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"clave": "nuevaclave1"}"""))
            .andExpect(status().isNoContent());

        // La vieja ya no sirve y la nueva sí.
        mvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"telefono": "3120000010", "clave": "secreta1"}"""))
            .andExpect(status().isUnauthorized());
        mvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"telefono": "3120000010", "clave": "nuevaclave1"}"""))
            .andExpect(status().isOk());
    }

    @Test
    @DisplayName("el equipo borra un precio equivocado de otra persona")
    void borrarPrecioAjeno() throws Exception {
        var tokenAdmin = admin("Admin precios", "3120000011");
        var tokenProductor = registrar("Reportante", "3120000012");

        var body = mvc.perform(post("/api/precios").header("Authorization", "Bearer " + tokenProductor)
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"productoId": 1, "mercadoId": 1, "unidadId": 4, "precio": 999999}"""))
            .andExpect(status().isCreated())
            .andReturn().getResponse().getContentAsString();
        var idPrecio = ((Number) JsonPath.read(body, "$.id")).longValue();

        mvc.perform(delete("/api/admin/precios/{id}", idPrecio)
                .header("Authorization", "Bearer " + tokenAdmin))
            .andExpect(status().isNoContent());

        // Borrado de verdad: ya no vuelve en la consulta.
        mvc.perform(delete("/api/admin/precios/{id}", idPrecio)
                .header("Authorization", "Bearer " + tokenAdmin))
            .andExpect(status().isNotFound());
    }

    @Test
    @DisplayName("un productor no puede borrar el precio de otro por la ruta de administración")
    void unProductorNoBorraAjenos() throws Exception {
        var token = registrar("Entrometido", "3120000013");

        mvc.perform(delete("/api/admin/precios/{id}", 1).header("Authorization", "Bearer " + token))
            .andExpect(status().isForbidden());
    }
}
