package com.surco.api.infraestructure.entry_points.monitoreo;

import java.time.Clock;
import java.time.Instant;
import java.util.List;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.tags.Tag;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.surco.api.domain.model.monitoreo.Calificacion;
import com.surco.api.domain.model.monitoreo.EventoUso;
import com.surco.api.domain.model.monitoreo.OrigenEvento;
import com.surco.api.domain.model.monitoreo.TipoEvento;
import com.surco.api.domain.usecase.monitoreo.CasoUsoCalificar;
import com.surco.api.domain.usecase.monitoreo.CasoUsoRegistrarEventos;
import com.surco.api.infraestructure.entry_points.AutorDelToken;

/**
 * Lo que los clientes reportan sobre su propio uso.
 *
 * <p>Las dos rutas son públicas porque consultar precios no exige cuenta y la mayor parte del uso
 * viene justamente de ahí. Cuando sí hay sesión, el autor lo decide el servidor leyendo el token:
 * el cliente nunca manda quién es, igual que al registrar un precio.
 */
@Tag(name = "Monitoreo", description = "Uso de la aplicación y calificaciones de los productores")
@RestController
@RequestMapping("/api")
class ControladorMonitoreo {

    private final CasoUsoRegistrarEventos registrarEventos;
    private final CasoUsoCalificar calificar;
    private final Clock reloj;

    ControladorMonitoreo(CasoUsoRegistrarEventos registrarEventos, CasoUsoCalificar calificar, Clock reloj) {
        this.registrarEventos = registrarEventos;
        this.calificar = calificar;
        this.reloj = reloj;
    }

    record EventoRequest(
            @NotBlank(message = "Falta el tipo de evento.") String tipo,
            Long productoId,
            Long mercadoId,
            String detalle,
            Instant fecha) {
    }

    record EventosRequest(
            @NotBlank(message = "Falta el identificador del dispositivo.") String dispositivo,
            String origen,
            @NotEmpty(message = "No hay eventos que registrar.") List<@Valid EventoRequest> eventos) {
    }

    record CalificacionRequest(
            @NotBlank(message = "Falta el identificador del dispositivo.") String dispositivo,
            @NotBlank(message = "Falta la funcionalidad calificada.") String funcionalidad,
            @NotNull(message = "Falta la calificación.")
            @Min(value = 1, message = "La calificación debe ser de 1 a 5 estrellas.")
            @Max(value = 5, message = "La calificación debe ser de 1 a 5 estrellas.") Integer estrellas,
            String comentario) {
    }

    @Operation(summary = "Registrar un lote de eventos de uso",
        description = "No requiere sesión. Los tipos desconocidos se descartan en lugar de rechazar el lote, "
            + "para que una versión vieja de la aplicación no empiece a fallar cuando se agregue un tipo nuevo.")
    @ApiResponse(responseCode = "202", description = "Eventos recibidos")
    @PostMapping("/eventos")
    @ResponseStatus(HttpStatus.ACCEPTED)
    void eventos(@Valid @RequestBody EventosRequest peticion, @AuthenticationPrincipal Jwt jwt) {
        var autor = AutorDelToken.idDe(jwt);
        // Una versión vieja del cliente no manda el origen: era la app, que es lo único que existía.
        var origen = OrigenEvento.de(peticion.origen()).orElse(OrigenEvento.APP);
        var ahora = reloj.instant();
        registrarEventos.ejecutar(peticion.eventos().stream()
            .flatMap(e -> TipoEvento.de(e.tipo()).stream()
                .map(tipo -> new EventoUso(null, tipo, origen, peticion.dispositivo(), autor, e.productoId(),
                    e.mercadoId(), e.detalle(), e.fecha() == null ? ahora : e.fecha())))
            .toList());
    }

    @Operation(summary = "Calificar una funcionalidad",
        description = "De 1 a 5 estrellas, con un comentario opcional. No requiere sesión.")
    @ApiResponse(responseCode = "201", description = "Calificación guardada")
    @PostMapping("/calificaciones")
    @ResponseStatus(HttpStatus.CREATED)
    void calificaciones(@Valid @RequestBody CalificacionRequest peticion, @AuthenticationPrincipal Jwt jwt) {
        calificar.ejecutar(new Calificacion(null, peticion.funcionalidad(), peticion.estrellas(),
            peticion.comentario(), peticion.dispositivo(), AutorDelToken.idDe(jwt), reloj.instant()));
    }
}
