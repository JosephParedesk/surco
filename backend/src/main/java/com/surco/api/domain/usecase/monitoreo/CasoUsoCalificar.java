
package com.surco.api.domain.usecase.monitoreo;

import com.surco.api.domain.model.monitoreo.Calificacion;
import com.surco.api.domain.model.monitoreo.gateways.RepositorioMonitoreo;

/** Guarda la nota que alguien le puso a una funcionalidad. */
public class CasoUsoCalificar {

    private final RepositorioMonitoreo monitoreo;

    public CasoUsoCalificar(RepositorioMonitoreo monitoreo) {
        this.monitoreo = monitoreo;
    }

    /** La validación de las estrellas y del comentario la hace el propio record. */
    public Calificacion ejecutar(Calificacion calificacion) {
        return monitoreo.guardarCalificacion(calificacion);
    }
}
