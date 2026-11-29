package com.surco.api.infraestructure.entry_points.precios;

import java.time.Instant;
import java.util.List;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.Size;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.surco.api.domain.model.precio.NuevoPrecio;
import com.surco.api.domain.model.precio.PrecioReportado;
import com.surco.api.domain.model.precio.Tendencia;
import com.surco.api.domain.model.usuario.Usuario;
import com.surco.api.domain.usecase.precio.CasoUsoBorrarPrecio;
import com.surco.api.domain.usecase.precio.CasoUsoConsultarPrecios;
import com.surco.api.domain.usecase.precio.CasoUsoCorregirPrecio;
import com.surco.api.domain.usecase.precio.CasoUsoRegistrarPrecio;
import com.surco.api.infraestructure.openapi.ConfiguracionOpenApi;
import com.surco.api.infraestructure.entry_points.AutorDelToken;

/** Registrar un precio (con sesión) y consultar precios (sin sesión). HU-08: los datos son de todos. */
@Tag(name = "Precios", description = "Consultar y registrar precios agropecuarios (HU-01 a HU-04, HU-08)")
@RestController
@RequestMapping("/api/precios")
class ControladorPrecios {

    private final CasoUsoRegistrarPrecio registrarPrecio;
    private final CasoUsoConsultarPrecios consultarPrecios;
    private final CasoUsoCorregirPrecio corregirPrecio;
    private final CasoUsoBorrarPrecio borrarPrecio;

    ControladorPrecios(CasoUsoRegistrarPrecio registrarPrecio, CasoUsoConsultarPrecios consultarPrecios,
            CasoUsoCorregirPrecio corregirPrecio, CasoUsoBorrarPrecio borrarPrecio) {
        this.registrarPrecio = registrarPrecio;
        this.consultarPrecios = consultarPrecios;
        this.corregirPrecio = corregirPrecio;
        this.borrarPrecio = borrarPrecio;
    }

    record NuevoPrecioRequest(
            @NotNull(message = "Elija el producto.") Long productoId,
            @NotNull(message = "Elija el mercado.") Long mercadoId,
            @NotNull(message = "Elija la unidad.") Long unidadId,
            @NotNull(message = "Escriba el precio.") @Positive(message = "El precio debe ser mayor que cero.")
            @Max(value = 999_999_999, message = "El precio es demasiado alto.") Integer precio,
            Tendencia tendencia,
            @Size(max = 36, message = "Clave de envío inválida.") String claveEnvio,
            Instant vendidoEn) {
    }

    record CorregirPrecioRequest(
            @NotNull(message = "Escriba el precio.") @Positive(message = "El precio debe ser mayor que cero.")
            @Max(value = 999_999_999, message = "El precio es demasiado alto.") Integer precio,
            Tendencia tendencia) {
    }

    record PrecioResponse(Long id, Long productoId, Long mercadoId, Long unidadId, Integer precio, Tendencia tendencia,
            Long usuarioId, String reportadoPor, Instant fecha) {
    }

    /** Más recientes primero. Con productoId devuelve el historial de ese producto. */
    @Operation(summary = "Consultar precios (no requiere sesión)",
        description = "Devuelve los últimos 500 precios, más recientes primero.")
    @ApiResponse(responseCode = "200", description = "Lista de precios con el nombre de quien reportó cada uno")
    @GetMapping
    List<PrecioResponse> listar(
            @Parameter(description = "Id del producto para ver solo su historial")
            @RequestParam(required = false) Long productoId) {
        return consultarPrecios.ejecutar(productoId).stream().map(ControladorPrecios::respuesta).toList();
    }

    @Operation(summary = "Registrar un precio (requiere sesión)",
        description = "Guarda el precio a nombre del productor del token. Si no se envía la tendencia, se calcula "
            + "contra el último precio del mismo producto, mercado y unidad. Un precio guardado sin señal (HU-12) "
            + "llega con claveEnvio y vendidoEn: si esa clave ya llegó, se devuelve el mismo precio sin duplicarlo.",
        security = @SecurityRequirement(name = ConfiguracionOpenApi.TOKEN))
    @ApiResponses({
        @ApiResponse(responseCode = "201", description = "Precio registrado"),
        @ApiResponse(responseCode = "400", description = "Precio inválido, o producto/mercado/unidad inexistente"),
        @ApiResponse(responseCode = "401", description = "Falta el token o ya venció")})
    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    PrecioResponse registrar(@Valid @RequestBody NuevoPrecioRequest peticion, @AuthenticationPrincipal Jwt jwt) {
        var nuevo = new NuevoPrecio(peticion.productoId(), peticion.mercadoId(), peticion.unidadId(), peticion.precio(),
            peticion.tendencia(), peticion.claveEnvio(), peticion.vendidoEn());
        return respuesta(registrarPrecio.ejecutar(nuevo, AutorDelToken.de(jwt)));
    }

    @Operation(summary = "Corregir un precio propio (requiere sesión)",
        description = "Cambia el valor de un precio que reportó el mismo productor. Si no se envía la tendencia, se "
            + "conserva la que tenía.",
        security = @SecurityRequirement(name = ConfiguracionOpenApi.TOKEN))
    @ApiResponses({
        @ApiResponse(responseCode = "200", description = "Precio corregido"),
        @ApiResponse(responseCode = "400", description = "Precio inválido"),
        @ApiResponse(responseCode = "401", description = "Falta el token o ya venció"),
        @ApiResponse(responseCode = "403", description = "El precio lo reportó otra persona"),
        @ApiResponse(responseCode = "404", description = "Ese precio ya no existe")})
    @PutMapping("/{id}")
    PrecioResponse corregir(@PathVariable Long id, @Valid @RequestBody CorregirPrecioRequest peticion,
            @AuthenticationPrincipal Jwt jwt) {
        return respuesta(corregirPrecio.ejecutar(id, peticion.precio(), peticion.tendencia(), AutorDelToken.de(jwt)));
    }

    @Operation(summary = "Borrar un precio propio (requiere sesión)",
        description = "Borra un precio que reportó el mismo productor, por ejemplo uno registrado dos veces.",
        security = @SecurityRequirement(name = ConfiguracionOpenApi.TOKEN))
    @ApiResponses({
        @ApiResponse(responseCode = "204", description = "Precio borrado"),
        @ApiResponse(responseCode = "401", description = "Falta el token o ya venció"),
        @ApiResponse(responseCode = "403", description = "El precio lo reportó otra persona"),
        @ApiResponse(responseCode = "404", description = "Ese precio ya no existe")})
    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    void borrar(@PathVariable Long id, @AuthenticationPrincipal Jwt jwt) {
        borrarPrecio.ejecutar(id, AutorDelToken.de(jwt));
    }

    private static PrecioResponse respuesta(PrecioReportado p) {
        var r = p.registro();
        return new PrecioResponse(r.id(), r.idProducto(), r.idMercado(), r.idUnidad(), r.precio(), r.tendencia(),
            r.idUsuario(), p.reportadoPor(), r.fechaRegistro());
    }
}
