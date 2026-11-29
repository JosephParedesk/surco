package com.surco.api;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

import com.jayway.jsonpath.JsonPath;

/** Pruebas de aceptación de la API (HU-05, HU-06, HU-08) contra H2 con el esquema real de Flyway. */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class IntegracionApiTest {

    @Autowired
    MockMvc mvc;

    private String registrar(String nombre, String telefono) throws Exception {
        var body = mvc.perform(post("/api/auth/registro").contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"nombre": "%s", "telefono": "%s", "clave": "secreta1", "autorizaDatos": true}""".formatted(nombre, telefono)))
            .andExpect(status().isCreated())
            .andExpect(jsonPath("$.usuario.nombre").value(nombre))
            .andReturn().getResponse().getContentAsString();
        return JsonPath.read(body, "$.token");
    }

    private org.springframework.test.web.servlet.ResultActions publicar(String token, String json) throws Exception {
        return mvc.perform(post("/api/precios").header("Authorization", "Bearer " + token)
            .contentType(MediaType.APPLICATION_JSON).content(json));
    }

    @Test
    void crearCuentaNoRepiteCelular() throws Exception {
        registrar("Ana", "3100000001");
        mvc.perform(post("/api/auth/registro").contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"nombre": "Otra", "telefono": "3100000001", "clave": "secreta1", "autorizaDatos": true}"""))
            .andExpect(status().isConflict())
            .andExpect(jsonPath("$.mensaje").value("Ya existe una cuenta con ese celular."));
    }

    @Test
    void crearCuentaValidaCelularYClave() throws Exception {
        mvc.perform(post("/api/auth/registro").contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"nombre": "Ana", "telefono": "12345", "clave": "secreta1", "autorizaDatos": true}"""))
            .andExpect(status().isBadRequest())
            .andExpect(jsonPath("$.mensaje").value("El celular debe tener 10 números y empezar por 3."));
        mvc.perform(post("/api/auth/registro").contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"nombre": "Ana", "telefono": "3100000009", "clave": "123", "autorizaDatos": true}"""))
            .andExpect(status().isBadRequest());
    }

    @Test
    void iniciarSesion() throws Exception {
        registrar("Don Jorge", "3100000002");
        mvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"telefono": "3100000002", "clave": "equivocada"}"""))
            .andExpect(status().isUnauthorized())
            .andExpect(jsonPath("$.mensaje").value("Número o contraseña incorrectos."));
        mvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"telefono": "3100000002", "clave": "secreta1"}"""))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.token").isNotEmpty())
            .andExpect(jsonPath("$.usuario.nombre").value("Don Jorge"));
    }

    @Test
    void registrarPrecioExigeSesion() throws Exception {
        mvc.perform(post("/api/precios").contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"productoId": 1, "mercadoId": 1, "unidadId": 4, "precio": 90000}"""))
            .andExpect(status().isUnauthorized());
        publicar("token-falso", """
            {"productoId": 1, "mercadoId": 1, "unidadId": 4, "precio": 90000}""")
            .andExpect(status().isUnauthorized());
    }

    @Test
    void precioRegistradoLoVenTodosYCalculaTendencia() throws Exception {
        var efrain = registrar("Don Efraín", "3100000003");
        var jorge = registrar("Don Jorge", "3100000004");

        publicar(efrain, """
            {"productoId": 6, "mercadoId": 4, "unidadId": 4, "precio": 38000}""")
            .andExpect(status().isCreated())
            .andExpect(jsonPath("$.tendencia").value("IGUAL"))
            .andExpect(jsonPath("$.reportadoPor").value("Don Efraín"));
        publicar(jorge, """
            {"productoId": 6, "mercadoId": 4, "unidadId": 4, "precio": 40000}""")
            .andExpect(jsonPath("$.tendencia").value("SUBE"));
        publicar(jorge, """
            {"productoId": 6, "mercadoId": 4, "unidadId": 4, "precio": 35000, "tendencia": "BAJA"}""")
            .andExpect(jsonPath("$.tendencia").value("BAJA"));

        // Un visitante sin sesión consulta el historial: más reciente primero, con el nombre de quien reportó.
        mvc.perform(get("/api/precios").param("productoId", "6"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.length()").value(3))
            .andExpect(jsonPath("$[0].precio").value(35000))
            .andExpect(jsonPath("$[0].reportadoPor").value("Don Jorge"))
            .andExpect(jsonPath("$[2].reportadoPor").value("Don Efraín"))
            .andExpect(jsonPath("$[0].fecha").isNotEmpty());
    }

    @Test
    void rechazaPrecioInvalidoYCatalogoInexistente() throws Exception {
        var token = registrar("Ana", "3100000005");
        publicar(token, """
            {"productoId": 1, "mercadoId": 1, "unidadId": 4, "precio": 0}""")
            .andExpect(status().isBadRequest())
            .andExpect(jsonPath("$.mensaje").value("El precio debe ser mayor que cero."));
        publicar(token, """
            {"productoId": 999, "mercadoId": 1, "unidadId": 4, "precio": 1000}""")
            .andExpect(status().isBadRequest())
            .andExpect(jsonPath("$.mensaje").value("No se pudo guardar: el producto, el mercado o la unidad no existen, o ese dato ya estaba registrado."));
    }

    /** HU-15: cada quien corrige y borra lo suyo, y nada de lo ajeno. */
    @Test
    void elProductorCorrigeYBorraSuPropioPrecio() throws Exception {
        var efrain = registrar("Don Efrain", "3100000011");
        var rosa = registrar("Dona Rosa", "3100000012");
        var cuerpo = publicar(efrain, """
            {"productoId": 1, "mercadoId": 1, "unidadId": 4, "precio": 100000}""")
            .andExpect(status().isCreated())
            .andReturn().getResponse().getContentAsString();
        var id = JsonPath.read(cuerpo, "$.id").toString();

        // Rosa no puede tocar el precio de Efrain.
        mvc.perform(put("/api/precios/" + id).header("Authorization", "Bearer " + rosa)
                .contentType(MediaType.APPLICATION_JSON).content("""
                    {"precio": 1}"""))
            .andExpect(status().isForbidden())
            .andExpect(jsonPath("$.mensaje").value("Solo puede corregir o borrar los precios que usted reportó."));
        mvc.perform(delete("/api/precios/" + id).header("Authorization", "Bearer " + rosa))
            .andExpect(status().isForbidden());

        // Efrain si: se equivoco de un cero.
        mvc.perform(put("/api/precios/" + id).header("Authorization", "Bearer " + efrain)
                .contentType(MediaType.APPLICATION_JSON).content("""
                    {"precio": 120000}"""))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.id").value(Long.parseLong(id)))
            .andExpect(jsonPath("$.precio").value(120000))
            .andExpect(jsonPath("$.reportadoPor").value("Don Efrain"));
        // Corregir cambia el mismo precio: no deja el viejo y uno nuevo al lado.
        mvc.perform(get("/api/precios").param("productoId", "1"))
            .andExpect(jsonPath("$[?(@.precio == 100000 && @.reportadoPor == 'Don Efrain')]").isEmpty());

        mvc.perform(delete("/api/precios/" + id).header("Authorization", "Bearer " + efrain))
            .andExpect(status().isNoContent());

        // Ya borrado, no se puede volver a tocar.
        mvc.perform(delete("/api/precios/" + id).header("Authorization", "Bearer " + efrain))
            .andExpect(status().isNotFound())
            .andExpect(jsonPath("$.mensaje").value("Ese precio ya no existe."));
    }

    /**
     * HU-12: el celular guardó el precio sin señal y lo manda después. Si la señal se cae antes de
     * que llegue la respuesta, lo vuelve a mandar con la misma clave y el precio no queda dos veces.
     */
    @Test
    void elPrecioGuardadoSinSenalNoSeDuplicaAlReenviarlo() throws Exception {
        var efrain = registrar("Don Efrain", "3100000013");
        var vendido = java.time.Instant.now().minus(java.time.Duration.ofHours(5)).truncatedTo(
            java.time.temporal.ChronoUnit.SECONDS);
        var json = """
            {"productoId": 2, "mercadoId": 1, "unidadId": 4, "precio": 77000,
             "claveEnvio": "5b0c1f9e-2a7d-4c3e-9f10-6d1a2b3c4d5e", "vendidoEn": "%s"}""".formatted(vendido);

        var primero = publicar(efrain, json).andExpect(status().isCreated())
            .andExpect(jsonPath("$.fecha").value(vendido.toString()))
            .andReturn().getResponse().getContentAsString();
        var segundo = publicar(efrain, json).andExpect(status().isCreated())
            .andReturn().getResponse().getContentAsString();

        org.assertj.core.api.Assertions.assertThat(JsonPath.<Object>read(segundo, "$.id"))
            .isEqualTo(JsonPath.read(primero, "$.id"));
        mvc.perform(get("/api/precios").param("productoId", "2"))
            .andExpect(jsonPath("$[?(@.precio == 77000)]", org.hamcrest.Matchers.hasSize(1)));
    }

    @Test
    void unPrecioDeHaceMasDeUnaSemanaYaNoSeRegistra() throws Exception {
        var efrain = registrar("Don Efrain", "3100000014");
        var viejo = java.time.Instant.now().minus(java.time.Duration.ofDays(8));
        publicar(efrain, """
            {"productoId": 2, "mercadoId": 1, "unidadId": 4, "precio": 77000,
             "claveEnvio": "0f3e9a52-1111-4c3e-9f10-6d1a2b3c4d5e", "vendidoEn": "%s"}""".formatted(viejo))
            .andExpect(status().isBadRequest())
            .andExpect(jsonPath("$.mensaje").value("Ese precio es de hace más de una semana y ya no se puede registrar."));
    }

    @Test
    void corregirYBorrarExigenSesion() throws Exception {
        mvc.perform(put("/api/precios/1").contentType(MediaType.APPLICATION_JSON).content("""
            {"precio": 1000}"""))
            .andExpect(status().isUnauthorized());
        mvc.perform(delete("/api/precios/1")).andExpect(status().isUnauthorized());
    }

    /** HU-09: la Ley 1581 exige autorización previa y expresa para tratar datos personales. */
    @Test
    void sinAutorizacionDeDatosNoSeCreaLaCuenta() throws Exception {
        mvc.perform(post("/api/auth/registro").contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"nombre": "Ana", "telefono": "3100000031", "clave": "secreta1", "autorizaDatos": false}"""))
            .andExpect(status().isBadRequest())
            .andExpect(jsonPath("$.mensaje")
                .value("Debe autorizar el tratamiento de sus datos para crear la cuenta."));

        // Tampoco si simplemente no viene el dato.
        mvc.perform(post("/api/auth/registro").contentType(MediaType.APPLICATION_JSON)
                .content("""
                    {"nombre": "Ana", "telefono": "3100000031", "clave": "secreta1"}"""))
            .andExpect(status().isBadRequest());
    }

    /** Sin esto, cualquiera con el celular de un productor puede probar contraseñas hasta acertar. */
    @Test
    void bloqueaElCelularDespuesDeCincoIntentosFallidos() throws Exception {
        registrar("Marleny", "3100000021");
        var equivocada = """
            {"telefono": "3100000021", "clave": "equivocada"}""";
        var correcta = """
            {"telefono": "3100000021", "clave": "secreta1"}""";

        for (var intento = 0; intento < 5; intento++) {
            mvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON).content(equivocada))
                .andExpect(status().isUnauthorized());
        }

        mvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON).content(equivocada))
            .andExpect(status().isTooManyRequests())
            .andExpect(jsonPath("$.mensaje").value("Demasiados intentos. Espere quince minutos y vuelva a intentar."));

        // Ni siquiera con la clave buena, mientras dure el bloqueo.
        mvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON).content(correcta))
            .andExpect(status().isTooManyRequests());

        // Y a otro productor no lo afecta.
        registrar("Hernando", "3100000022");
        mvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON).content("""
                {"telefono": "3100000022", "clave": "secreta1"}"""))
            .andExpect(status().isOk());
    }

    /** El tablero web se sirve desde otro puerto, así que la API debe permitirle el acceso (CORS). */
    @Test
    void elTableroWebPuedeConsultarLaApiDesdeOtroOrigen() throws Exception {
        mvc.perform(get("/api/catalogo").header("Origin", "http://localhost:8090"))
            .andExpect(status().isOk())
            .andExpect(header().string("Access-Control-Allow-Origin", "http://localhost:8090"));
    }

    /** Y ningún otro sitio: una página cualquiera no puede llamar a la API con la sesión del productor. */
    @Test
    void unSitioDesconocidoNoPuedeLlamarALaApi() throws Exception {
        mvc.perform(get("/api/catalogo").header("Origin", "https://sitio-cualquiera.com"))
            .andExpect(header().doesNotExist("Access-Control-Allow-Origin"));
    }
}
