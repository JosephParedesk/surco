package com.surco.api.infraestructure.driver_adapters.jpa_repository.monitoreo;

import java.time.Instant;
import java.util.List;

import org.springframework.data.domain.Limit;
import org.springframework.stereotype.Repository;

import com.surco.api.domain.model.monitoreo.Calificacion;
import com.surco.api.domain.model.monitoreo.EventoUso;
import com.surco.api.domain.model.monitoreo.Metricas;
import com.surco.api.domain.model.monitoreo.TipoEvento;
import com.surco.api.domain.model.monitoreo.gateways.RepositorioMonitoreo;

import static com.surco.api.infraestructure.driver_adapters.jpa_repository.ValoresDeConsulta.conteo;
import static com.surco.api.infraestructure.driver_adapters.jpa_repository.ValoresDeConsulta.textoOVacio;

@Repository
class AdaptadorRepositorioMonitoreo implements RepositorioMonitoreo {

    private final EventoUsoDataRepositorio eventos;
    private final CalificacionDataRepositorio calificaciones;

    AdaptadorRepositorioMonitoreo(EventoUsoDataRepositorio eventos, CalificacionDataRepositorio calificaciones) {
        this.eventos = eventos;
        this.calificaciones = calificaciones;
    }

    @Override
    public void guardarEventos(List<EventoUso> nuevos) {
        eventos.saveAll(nuevos.stream()
            .map(e -> new EventoUsoData(e.tipo().name(), e.origen().name(), e.dispositivo(), e.idUsuario(),
                e.idProducto(), e.idMercado(), e.detalle(), e.fecha()))
            .toList());
    }

    @Override
    public Calificacion guardarCalificacion(Calificacion calificacion) {
        var guardada = calificaciones.save(new CalificacionData(calificacion.funcionalidad(),
            calificacion.estrellas(), calificacion.comentario(), calificacion.dispositivo(),
            calificacion.idUsuario(), calificacion.fecha()));
        return new Calificacion(guardada.getId(), guardada.getFuncionalidad(), guardada.getEstrellas(),
            guardada.getComentario(), guardada.getDispositivo(), guardada.getIdUsuario(), guardada.getFecha());
    }

    @Override
    public Metricas metricas(Instant desde, Instant hasta, int tope) {
        var resumen = eventos.resumen(desde, hasta);
        var totales = resumen.isEmpty() ? new Object[] {0, 0, 0} : resumen.get(0);
        return new Metricas(
            conteo(totales[0]),
            conteo(totales[1]),
            conteo(totales[2]),
            conteos(eventos.porTipo(desde, hasta), Integer.MAX_VALUE),
            conteos(eventos.productos(TipoEvento.VER_PRODUCTO.name(), desde, hasta), tope),
            conteos(eventos.productos(TipoEvento.COMPARTIR.name(), desde, hasta), tope),
            conteos(eventos.filtros(desde, hasta), tope),
            conteos(eventos.porDia(desde, hasta), Integer.MAX_VALUE),
            calificaciones.promedios(desde, hasta).stream()
                .map(f -> new Metricas.Puntaje(textoOVacio(f[0]), ((Number) f[1]).doubleValue(), conteo(f[2])))
                .toList(),
            calificaciones
                .findByComentarioIsNotNullAndFechaGreaterThanEqualAndFechaLessThanOrderByFechaDesc(
                    desde, hasta, Limit.of(tope))
                .stream()
                .map(c -> new Metricas.Opinion(c.getFuncionalidad(), c.getEstrellas(), c.getComentario(),
                    c.getFecha()))
                .toList());
    }

    private static List<Metricas.Conteo> conteos(List<Object[]> filas, int tope) {
        return filas.stream()
            .limit(tope)
            .map(f -> new Metricas.Conteo(textoOVacio(f[0]), conteo(f[1])))
            .toList();
    }
}
