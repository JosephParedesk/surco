package com.surco.api.infraestructure.entry_points.auth;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;

import jakarta.validation.Valid;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.surco.api.domain.model.usuario.CuentaAcceso;
import com.surco.api.domain.model.usuario.Sesion;
import com.surco.api.domain.usecase.usuario.CasoUsoCrearCuenta;
import com.surco.api.domain.usecase.usuario.CasoUsoIniciarSesion;

/** Crear cuenta e iniciar sesión con celular y contraseña (HU-05, HU-06). */
@Tag(name = "Cuentas", description = "Crear cuenta e iniciar sesión (HU-05, HU-06)")
@RestController
@RequestMapping("/api/auth")
class ControladorAutenticacion {

    private final CasoUsoCrearCuenta crearCuenta;
    private final CasoUsoIniciarSesion iniciarSesion;

    ControladorAutenticacion(CasoUsoCrearCuenta crearCuenta, CasoUsoIniciarSesion iniciarSesion) {
        this.crearCuenta = crearCuenta;
        this.iniciarSesion = iniciarSesion;
    }

    record RegistroRequest(
            @NotBlank(message = "Escriba su nombre.") @Size(max = 100, message = "El nombre es muy largo.") String nombre,
            @NotBlank(message = "Escriba su número de celular.")
            @Pattern(regexp = "3\\d{9}", message = "El celular debe tener 10 números y empezar por 3.") String telefono,
            @NotBlank(message = "Escriba una contraseña.")
            @Size(min = CuentaAcceso.CLAVE_MINIMO, max = CuentaAcceso.CLAVE_MAXIMO,
                message = CuentaAcceso.MENSAJE_LARGO_CLAVE) String clave,

            // HU-09: sin esta casilla no hay cuenta. El mensaje es el que ve el productor en la app.
            @AssertTrue(message = "Debe autorizar el tratamiento de sus datos para crear la cuenta.")
            Boolean autorizaDatos) {
    }

    record LoginRequest(@NotBlank(message = "Escriba su número de celular.") String telefono,
            @NotBlank(message = "Escriba su contraseña.") String clave) {
    }

    record UsuarioResponse(Long id, String nombre, String telefono) {
    }

    record SesionResponse(String token, UsuarioResponse usuario) {
    }

    @Operation(summary = "Crear una cuenta de productor",
        description = "Crea la cuenta y devuelve el token de sesión, listo para registrar precios.")
    @ApiResponses({
        @ApiResponse(responseCode = "201", description = "Cuenta creada; devuelve el token"),
        @ApiResponse(responseCode = "400",
            description = "Datos inválidos, o falta la autorización de tratamiento de datos (HU-09)"),
        @ApiResponse(responseCode = "409", description = "Ya existe una cuenta con ese celular")})
    @PostMapping("/registro")
    @ResponseStatus(HttpStatus.CREATED)
    SesionResponse registro(@Valid @RequestBody RegistroRequest peticion) {
        return respuesta(crearCuenta.ejecutar(peticion.nombre(), peticion.telefono(), peticion.clave(),
            Boolean.TRUE.equals(peticion.autorizaDatos())));
    }

    @Operation(summary = "Iniciar sesión",
        description = "Devuelve el token de sesión, válido por 30 días.")
    @ApiResponses({
        @ApiResponse(responseCode = "200", description = "Sesión iniciada; devuelve el token"),
        @ApiResponse(responseCode = "401", description = "Número o contraseña incorrectos")})
    @PostMapping("/login")
    SesionResponse login(@Valid @RequestBody LoginRequest peticion) {
        return respuesta(iniciarSesion.ejecutar(peticion.telefono(), peticion.clave()));
    }

    private static SesionResponse respuesta(Sesion sesion) {
        var u = sesion.usuario();
        return new SesionResponse(sesion.token(), new UsuarioResponse(u.id(), u.nombre(), u.telefono()));
    }
}
