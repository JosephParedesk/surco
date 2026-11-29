
package com.surco.api.domain.model.monitoreo;

import java.util.Optional;

/**
 * Lo que una persona hizo en la aplicación.
 *
 * <p>Es un enumerado cerrado y no un texto libre: el cliente solo puede mandar estos valores, y
 * uno que no exista se descarta en vez de ensuciar el panel. Agregar un tipo nuevo es agregarlo
 * aquí y en el cliente, nunca solo en el cliente.
 */
public enum TipoEvento {
    ABRIR_APP,
    VER_PRODUCTO,
    BUSCAR,
    FILTRAR,
    COMPARTIR,
    REGISTRAR_PRECIO,
    CORREGIR_PRECIO,
    BORRAR_PRECIO,
    CREAR_PRODUCTO,
    SEGUIR_PRODUCTO,
    ABRIR_AYUDA,
    ABRIR_WHATSAPP,
    INICIAR_SESION,
    CREAR_CUENTA,
    DESCARGAR_INFORME;

    /** El tipo que mando el cliente, o vacio si no lo reconocemos. */
    public static Optional<TipoEvento> de(String nombre) {
        for (var tipo : values()) {
            if (tipo.name().equalsIgnoreCase(nombre)) {
                return Optional.of(tipo);
            }
        }
        return Optional.empty();
    }
}
