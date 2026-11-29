
package com.surco.api.domain.model.monitoreo;

import java.util.Optional;

/** Desde dónde se hizo: el teléfono o el tablero web. */
public enum OrigenEvento {
    APP,
    TABLERO;

    /** El origen que mandó el cliente, o vacío si no lo reconocemos. */
    public static Optional<OrigenEvento> de(String nombre) {
        for (var origen : values()) {
            if (origen.name().equalsIgnoreCase(nombre)) {
                return Optional.of(origen);
            }
        }
        return Optional.empty();
    }
}
