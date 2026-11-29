package com.surco.api.domain.usecase.precio;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;

import com.surco.api.domain.model.exception.ReglaNegocioException;

import com.surco.api.domain.model.precio.NuevoPrecio;
import com.surco.api.domain.model.precio.PrecioReportado;
import com.surco.api.domain.model.precio.RegistroPrecio;
import com.surco.api.domain.model.precio.Tendencia;
import com.surco.api.domain.model.precio.gateways.AvisadorDePrecios;
import com.surco.api.domain.model.precio.gateways.RepositorioRegistroPrecio;
import com.surco.api.domain.model.usuario.Usuario;

/** HU-04 / HU-08: un productor con sesión registra un precio que ve toda la comunidad. */
public class CasoUsoRegistrarPrecio {

    /** Cuánto puede llevar un precio guardado en el celular sin señal antes de que ya no sirva. */
    static final Duration MAXIMO_SIN_SENAL = Duration.ofDays(7);

    private final RepositorioRegistroPrecio registros;
    private final AvisadorDePrecios avisos;
    private final Clock reloj;

    public CasoUsoRegistrarPrecio(RepositorioRegistroPrecio registros, AvisadorDePrecios avisos, Clock reloj) {
        this.registros = registros;
        this.avisos = avisos;
        this.reloj = reloj;
    }

    /**
     * Guarda el precio que reporta un productor.
     *
     * @param nuevo producto, mercado, unidad, precio y, opcionalmente, la tendencia marcada por el productor;
     *     si viene sin tendencia se calcula contra el último precio del mismo producto, mercado y unidad
     * @param autor productor autenticado, tomado del token de sesión y nunca del cuerpo de la petición
     * @return el precio guardado, con su id y su fecha, junto al nombre de quien lo reportó
     */
    public PrecioReportado ejecutar(NuevoPrecio nuevo, Usuario autor) {
        // HU-12: si este precio ya había llegado, el reenvío devuelve el mismo en vez de duplicarlo.
        if (nuevo.claveEnvio() != null) {
            var yaLlego = registros.porClaveEnvio(autor.id(), nuevo.claveEnvio());
            if (yaLlego.isPresent()) {
                return new PrecioReportado(yaLlego.get(), autor.nombre());
            }
        }
        var fecha = fechaDeVenta(nuevo.vendidoEn());
        var anterior = registros.ultimo(nuevo.idProducto(), nuevo.idMercado(), nuevo.idUnidad())
            .map(RegistroPrecio::precio)
            .orElse(null);
        var tendencia = nuevo.tendencia() != null ? nuevo.tendencia() : Tendencia.calcular(nuevo.precio(), anterior);
        var guardado = registros.guardar(new RegistroPrecio(null, nuevo.idProducto(), nuevo.idMercado(), autor.id(),
            nuevo.idUnidad(), nuevo.precio(), tendencia, fecha), nuevo.claveEnvio());
        // El aviso sale después de guardar y nunca falla hacia afuera: si la notificación no llega,
        // el precio igual quedó registrado.
        avisos.precioNuevo(guardado);
        return new PrecioReportado(guardado, autor.nombre());
    }

    /**
     * Un precio guardado sin señal queda con la hora en que el productor lo guardó, no con la hora en
     * que volvió la conexión: el precio de las siete de la mañana no es el de las seis de la tarde.
     *
     * <p>La hora la pone el celular, así que una hora futura (reloj adelantado) se toma como ahora, y
     * uno de hace más de una semana se rechaza: ya no dice nada del precio de hoy.
     */
    private Instant fechaDeVenta(Instant vendidoEn) {
        var ahora = reloj.instant();
        if (vendidoEn == null || vendidoEn.isAfter(ahora)) {
            return ahora;
        }
        if (vendidoEn.isBefore(ahora.minus(MAXIMO_SIN_SENAL))) {
            throw new ReglaNegocioException(ReglaNegocioException.Tipo.PRECIO_MUY_VIEJO);
        }
        return vendidoEn;
    }

}
