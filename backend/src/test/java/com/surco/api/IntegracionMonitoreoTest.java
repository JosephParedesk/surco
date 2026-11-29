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
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

import com.jayway.jsonpath.JsonPath;

/**
 * Monitoreo de uso y panel de administración, contra H2 con el esquema real de Flyway.
 *
 * <p>Vale la pena que sean pruebas de integración y no unitarias: lo que puede fallar aquí es el
 * SQL del resumen, que se escribe a mano y no lo revisa el compilador.
 */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
@DisplayName("Monitoreo de uso y panel de administración")
class IntegracionMonitoreoTest {

    private static final String DISPOSITIVO = "4f1a2b3c-aaaa-bbbb-cccc-000000000001";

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

    private String registrarAdmin(String nombre, String telefono) throws Exception {
        var token = registrar(nombre, telefono);
        jdbc.update("UPDATE usuario SET es_admin = TRUE WHERE telefono = ?", telefono);
        return token;
    }

    private void mandarEventos(String cuerpo) throws Exception {
        mvc.perform(post("/api/eventos").contentType(MediaType.APPLICATION_JSON).content(cuerpo))
            .andExpect(status().isAccepted());
    }

    @Test
    @DisplayName("un visitante sin cuenta puede reportar lo que hizo")
    void visitanteSinCuentaReportaEventos() throws Exception {
        mandarEventos("""
            {"dispositivo": "%s", "origen": "app", "eventos": [
              {"tipo": "ABRIR_APP"},
              {"tipo": "VER_PRODUCTO", "productoId": 1},
              {"tipo": "FILTRAR", "detalle": "mercado"}
            ]}""".formatted(DISPOSITIVO));
    }

    @Test
    @DisplayName("un tipo que el servidor no conoce se descarta sin tumbar el lote")
    void tipoDesconocidoNoTumbaElLote() throws Exception {
        mandarEventos("""
            {"dispositivo": "%s", "origen": "app", "eventos": [
              {"tipo": "ESTO_NO_EXISTE"},
              {"tipo": "ABRIR_AYUDA"}
            ]}""".formatted(DISPOSITIVO));
    }

    @Test
    @DisplayName("un lote sin eventos o sin dispositivo se rechaza")
    void loteInvalidoSeRechaza() throws Exception {
        mvc.perform(post("/api/eventos").contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"dispositivo": "abc", "origen": "app", "eventos": []}"""))
            .andExpect(status().isBadRequest());
        mvc.perform(post("/api/eventos").contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"dispositivo": "", "origen": "app", "eventos": [{"tipo": "ABRIR_APP"}]}"""))
            .andExpect(status().isBadRequest());
    }

    @Test
    @DisplayName("se puede calificar sin cuenta, pero solo de una a cinco estrellas")
    void calificarSinCuenta() throws Exception {
        mvc.perform(post("/api/calificaciones").contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"dispositivo": "%s", "funcionalidad": "buscar", "estrellas": 4,
                     "comentario": "Fácil de usar"}""".formatted(DISPOSITIVO)))
            .andExpect(status().isCreated());

        mvc.perform(post("/api/calificaciones").contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"dispositivo": "%s", "funcionalidad": "buscar", "estrellas": 9}""".formatted(DISPOSITIVO)))
            .andExpect(status().isBadRequest())
            .andExpect(jsonPath("$.mensaje").value("La calificación debe ser de 1 a 5 estrellas."));
    }

    @Test
    @DisplayName("el panel exige sesión")
    void panelExigeSesion() throws Exception {
        mvc.perform(get("/api/admin/metricas")).andExpect(status().isUnauthorized());
    }

    @Test
    @DisplayName("una cuenta de productor normal no entra al panel")
    void productorNormalNoEntraAlPanel() throws Exception {
        var token = registrar("Doña Rosa", "3100000301");

        mvc.perform(get("/api/admin/metricas").header("Authorization", "Bearer " + token))
            .andExpect(status().isForbidden())
            .andExpect(jsonPath("$.mensaje").value("Esta sección es solo para administradores."));
    }

    @Test
    @DisplayName("el administrador ve el resumen con los conteos del periodo")
    void administradorVeElResumen() throws Exception {
        var token = registrarAdmin("Joseph", "3100000302");
        var dispositivo = "resumen-" + System.nanoTime();

        // Dos consultas del mismo producto y una de otro: el más consultado debe ser el primero.
        mandarEventos("""
            {"dispositivo": "%s", "origen": "app", "eventos": [
              {"tipo": "VER_PRODUCTO", "productoId": 1},
              {"tipo": "VER_PRODUCTO", "productoId": 1},
              {"tipo": "VER_PRODUCTO", "productoId": 2},
              {"tipo": "COMPARTIR", "productoId": 1},
              {"tipo": "FILTRAR", "detalle": "categoría"},
              {"tipo": "FILTRAR", "detalle": "categoría"},
              {"tipo": "FILTRAR", "detalle": "mercado"}
            ]}""".formatted(dispositivo));
        mvc.perform(post("/api/calificaciones").contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"dispositivo": "%s", "funcionalidad": "registrar_precio", "estrellas": 5,
                     "comentario": "Quedó muy sencillo"}""".formatted(dispositivo)))
            .andExpect(status().isCreated());

        mvc.perform(get("/api/admin/metricas").param("dias", "30")
                .header("Authorization", "Bearer " + token))
            .andExpect(status().isOk())
            // Los conteos agregados salen de SQL escrito a mano: esto es lo que se está probando.
            .andExpect(jsonPath("$.productosConsultados[0].veces").value(2))
            .andExpect(jsonPath("$.productosCompartidos[0].veces").value(1))
            .andExpect(jsonPath("$.filtrosUsados[0].etiqueta").value("categoría"))
            .andExpect(jsonPath("$.filtrosUsados[0].veces").value(2))
            .andExpect(jsonPath("$.calificaciones[0].funcionalidad").value("registrar_precio"))
            .andExpect(jsonPath("$.calificaciones[0].promedio").value(5.0))
            .andExpect(jsonPath("$.comentarios[0].comentario").value("Quedó muy sencillo"))
            .andExpect(jsonPath("$.porDia").isNotEmpty())
            .andExpect(jsonPath("$.porTipo").isNotEmpty());
    }

    @Test
    @DisplayName("un periodo fuera de rango se rechaza")
    void periodoFueraDeRango() throws Exception {
        var token = registrarAdmin("Ana", "3100000303");

        mvc.perform(get("/api/admin/metricas").param("dias", "0")
                .header("Authorization", "Bearer " + token))
            .andExpect(status().isBadRequest());
    }

    @Test
    @DisplayName("la señal de vida responde sin sesión y sin tocar la base")
    void senalDeVida() throws Exception {
        mvc.perform(get("/api/salud"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.estado").value("ok"));
    }
}
