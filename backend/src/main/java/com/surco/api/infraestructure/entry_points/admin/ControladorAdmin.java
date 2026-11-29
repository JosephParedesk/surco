package com.surco.api.infraestructure.entry_points.admin;

import java.time.Clock;
import java.time.Duration;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.validation.annotation.Validated;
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

import java.time.Instant;
import java.util.List;

import com.surco.api.domain.model.usuario.CuentaAcceso;
import com.surco.api.domain.model.monitoreo.Metricas;
import com.surco.api.domain.model.usuario.CuentaResumen;
import com.surco.api.domain.usecase.monitoreo.CasoUsoConsultarMetricas;
import com.surco.api.domain.usecase.precio.CasoUsoBorrarPrecioDeCualquiera;
import com.surco.api.domain.usecase.usuario.CasoUsoCrearCuentaDeProductor;
import com.surco.api.domain.usecase.usuario.CasoUsoListarCuentas;
import com.surco.api.domain.usecase.usuario.CasoUsoRestablecerClave;
import com.surco.api.infraestructure.openapi.ConfiguracionOpenApi;
import com.surco.api.infraestructure.entry_points.AutorDelToken;

/**
 * Lo que solo puede hacer el equipo del proyecto: crear cuentas, ponerle clave nueva a quien la
 * olvidó, borrar precios mal digitados y ver el resumen de uso. Solo para cuentas marcadas como
 * administradoras en la base de datos.
 */
@Tag(name = "Administración", description = "Cuentas, precios equivocados y resumen de uso (solo administradores)")
@RestController
@RequestMapping("/api/admin")
@Validated
class ControladorAdmin {

    /** Lo que muestra el panel cuando se abre sin elegir rango. */
    private static final int DIAS_POR_DEFECTO = 30;

    private final CasoUsoConsultarMetricas consultarMetricas;
    private final CasoUsoCrearCuentaDeProductor crearCuenta;
    private final CasoUsoListarCuentas listarCuentas;
    private final CasoUsoRestablecerClave restablecerClave;
    private final CasoUsoBorrarPrecioDeCualquiera borrarPrecio;
    private final Clock reloj;

    ControladorAdmin(CasoUsoConsultarMetricas consultarMetricas, CasoUsoCrearCuentaDeProductor crearCuenta,
            CasoUsoListarCuentas listarCuentas, CasoUsoRestablecerClave restablecerClave,
            CasoUsoBorrarPrecioDeCualquiera borrarPrecio, Clock reloj) {
        this.consultarMetricas = consultarMetricas;
        this.crearCuenta = crearCuenta;
        this.listarCuentas = listarCuentas;
        this.restablecerClave = restablecerClave;
        this.borrarPrecio = borrarPrecio;
        this.reloj = reloj;
    }

    record NuevaCuentaRequest(
            @NotBlank(message = "Escriba el nombre del productor.") String nombre,
            @NotBlank(message = "Escriba el celular.")
            @Pattern(regexp = "3\\d{9}", message = "El celular debe tener 10 números y empezar por 3.")
            String telefono,
            @NotBlank(message = "Escriba la contraseña.")
            @Size(min = CuentaAcceso.CLAVE_MINIMO, max = CuentaAcceso.CLAVE_MAXIMO,
                message = CuentaAcceso.MENSAJE_LARGO_CLAVE) String clave,
            @NotNull(message = "Confirme que el productor firmó la autorización de datos.")
            Boolean autorizacionFirmada) {
    }

    record ClaveNuevaRequest(
            @NotBlank(message = "Escriba la contraseña.")
            @Size(min = CuentaAcceso.CLAVE_MINIMO, max = CuentaAcceso.CLAVE_MAXIMO,
                message = CuentaAcceso.MENSAJE_LARGO_CLAVE) String clave) {
    }

    record CuentaResponse(Long id, String nombre, String telefono, Instant fechaCreacion,
            boolean autorizoDatos, String politicaVersion, boolean esAdmin, long precios) {
    }

    @Operation(summary = "Crear la cuenta de un productor (solo administradores)",
        description = "El equipo crea las cuentas en los talleres. La autorización de tratamiento de datos "
            + "se recoge firmada en papel; aquí solo se deja la constancia.",
        security = @SecurityRequirement(name = ConfiguracionOpenApi.TOKEN))
    @ApiResponses({
        @ApiResponse(responseCode = "201", description = "Cuenta creada"),
        @ApiResponse(responseCode = "400", description = "Datos inválidos o falta la autorización firmada"),
        @ApiResponse(responseCode = "403", description = "La cuenta no es administradora"),
        @ApiResponse(responseCode = "409", description = "Ya existe una cuenta con ese celular")})
    @PostMapping("/cuentas")
    @ResponseStatus(HttpStatus.CREATED)
    CuentaResponse crearCuenta(@Valid @RequestBody NuevaCuentaRequest peticion,
            @AuthenticationPrincipal Jwt jwt) {
        return respuesta(crearCuenta.ejecutar(AutorDelToken.de(jwt), peticion.nombre(), peticion.telefono(),
            peticion.clave(), Boolean.TRUE.equals(peticion.autorizacionFirmada())));
    }

    @Operation(summary = "Listar las cuentas (solo administradores)",
        description = "Quién tiene cuenta, cuándo se creó, si autorizó el tratamiento de datos y cuántos "
            + "precios ha reportado. Sirve de registro de cumplimiento de la Ley 1581.",
        security = @SecurityRequirement(name = ConfiguracionOpenApi.TOKEN))
    @ApiResponses({
        @ApiResponse(responseCode = "200", description = "Las cuentas, de la más reciente a la más antigua"),
        @ApiResponse(responseCode = "403", description = "La cuenta no es administradora")})
    @GetMapping("/cuentas")
    List<CuentaResponse> cuentas(@AuthenticationPrincipal Jwt jwt) {
        return listarCuentas.ejecutar(AutorDelToken.de(jwt)).stream().map(ControladorAdmin::respuesta).toList();
    }

    @Operation(summary = "Restablecer la contraseña de un productor (solo administradores)",
        description = "Para cuando alguien la olvida. También desbloquea la cuenta si quedó bloqueada por "
            + "intentos fallidos.",
        security = @SecurityRequirement(name = ConfiguracionOpenApi.TOKEN))
    @ApiResponses({
        @ApiResponse(responseCode = "204", description = "Contraseña cambiada"),
        @ApiResponse(responseCode = "403", description = "La cuenta no es administradora"),
        @ApiResponse(responseCode = "404", description = "Esa cuenta ya no existe")})
    @PutMapping("/cuentas/{id}/clave")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    void cambiarClave(@PathVariable Long id, @Valid @RequestBody ClaveNuevaRequest peticion,
            @AuthenticationPrincipal Jwt jwt) {
        restablecerClave.ejecutar(AutorDelToken.de(jwt), id, peticion.clave());
    }

    @Operation(summary = "Borrar un precio equivocado de cualquier persona (solo administradores)",
        description = "Un precio mal digitado tuerce la estadística del tablero y quien lo reportó puede no "
            + "darse cuenta. Cada productor sigue pudiendo borrar los suyos desde la aplicación.",
        security = @SecurityRequirement(name = ConfiguracionOpenApi.TOKEN))
    @ApiResponses({
        @ApiResponse(responseCode = "204", description = "Precio borrado"),
        @ApiResponse(responseCode = "403", description = "La cuenta no es administradora"),
        @ApiResponse(responseCode = "404", description = "Ese precio ya no existe")})
    @DeleteMapping("/precios/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    void borrarPrecio(@PathVariable Long id, @AuthenticationPrincipal Jwt jwt) {
        borrarPrecio.ejecutar(id, AutorDelToken.de(jwt));
    }

    @Operation(summary = "Resumen de uso (solo administradores)",
        description = "Cuántas personas usan la aplicación, qué productos consultan, qué comparten, qué "
            + "filtran y cómo califican las funcionalidades.",
        security = @SecurityRequirement(name = ConfiguracionOpenApi.TOKEN))
    @ApiResponses({
        @ApiResponse(responseCode = "200", description = "Resumen del periodo"),
        @ApiResponse(responseCode = "401", description = "Falta el token o ya venció"),
        @ApiResponse(responseCode = "403", description = "La cuenta no es administradora")})
    @GetMapping("/metricas")
    Metricas metricas(
            @Parameter(description = "Cuántos días hacia atrás mirar")
            @RequestParam(defaultValue = "" + DIAS_POR_DEFECTO)
            @Min(value = 1, message = "El periodo mínimo es de un día.")
            @Max(value = 365, message = "El periodo máximo es de un año.") int dias,
            @AuthenticationPrincipal Jwt jwt) {
        var hasta = reloj.instant();
        return consultarMetricas.ejecutar(AutorDelToken.de(jwt), hasta.minus(Duration.ofDays(dias)), hasta);
    }

    private static CuentaResponse respuesta(CuentaResumen c) {
        return new CuentaResponse(c.usuario().id(), c.usuario().nombre(), c.usuario().telefono(),
            c.fechaCreacion(), c.autorizoDatos(), c.politicaVersion(), c.esAdmin(), c.precios());
    }
}
