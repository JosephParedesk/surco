package com.surco.api.infraestructure.driver_adapters.memoria;

import java.time.Clock;
import java.time.Duration;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.TimeUnit;

import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import com.surco.api.domain.model.usuario.IntentosFallidos;
import com.surco.api.domain.model.usuario.gateways.RepositorioIntentos;

/**
 * Lleva los intentos fallidos en la memoria del servidor.
 *
 * <p>Se eligió memoria y no base de datos porque un intento fallido no es información que valga la
 * pena conservar: si el servidor se reinicia, lo peor que pasa es que un atacante recupere cinco
 * intentos, y a cambio no se escribe en disco en cada clave equivocada.
 *
 * <p>DEUDA: sirve para un solo servidor. El día que la API corra en varias instancias, cada una
 * llevaría su propio contador y habría que mover esto a una base compartida (Redis o la misma
 * PostgreSQL).
 */
@Component
class IntentosEnMemoria implements RepositorioIntentos {

    private final Map<String, IntentosFallidos> porTelefono = new ConcurrentHashMap<>();
    private final Clock reloj;

    IntentosEnMemoria(Clock reloj) {
        this.reloj = reloj;
    }

    @Override
    public IntentosFallidos de(String telefono) {
        return porTelefono.getOrDefault(telefono, IntentosFallidos.NINGUNO);
    }

    @Override
    public void guardar(String telefono, IntentosFallidos intentos) {
        porTelefono.put(telefono, intentos);
    }

    @Override
    public void limpiar(String telefono) {
        porTelefono.remove(telefono);
    }

    /** Barrido cada hora: sin esto el mapa crecería con un registro por cada celular probado. */
    @Scheduled(fixedDelay = 1, timeUnit = TimeUnit.HOURS)
    void olvidarLosViejos() {
        var limite = reloj.instant().minus(Duration.ofHours(1));
        porTelefono.values().removeIf(i -> i.desde() == null || i.desde().isBefore(limite));
    }
}
