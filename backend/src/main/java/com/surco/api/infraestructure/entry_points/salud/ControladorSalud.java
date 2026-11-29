package com.surco.api.infraestructure.entry_points.salud;

import java.time.Clock;
import java.time.Instant;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.tags.Tag;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Señal de vida del servidor.
 *
 * <p>A propósito no toca la base de datos. Es la ruta que golpea el keep-alive cada pocos minutos,
 * y si consultara la base mantendría despierto también el servidor de datos, que en los planes
 * gratuitos se cobra por horas de cómputo: el servicio quedaría despierto a costa de gastarse la
 * cuota de la base.
 */
@Tag(name = "Salud", description = "Señal de vida del servidor")
@RestController
class ControladorSalud {

    private final Clock reloj;

    ControladorSalud(Clock reloj) {
        this.reloj = reloj;
    }

    record SaludResponse(String estado, Instant momento) {
    }

    @Operation(summary = "Señal de vida", description = "Responde sin consultar la base de datos.")
    @ApiResponse(responseCode = "200", description = "El servidor está arriba")
    @GetMapping("/api/salud")
    SaludResponse salud() {
        return new SaludResponse("ok", reloj.instant());
    }
}
