package com.surco.api.domain.model.usuario.gateways;

import java.util.Map;
import java.util.Set;

public interface RepositorioUsuario {

    /**
     * Nombres de los productores para mostrarlos junto a los precios que reportaron.
     *
     * @param ids identificadores de los usuarios buscados
     * @return un mapa id → nombre; los ids que no existan simplemente no aparecen
     */
    Map<Long, String> nombresPorId(Set<Long> ids);

    /**
     * Si la cuenta es administradora: crea cuentas, borra precios ajenos y ve el resumen de uso.
     *
     * <p>Se pregunta en cada petición y no se guarda en el token: los tokens duran treinta días,
     * así que un permiso metido ahí seguiría valiendo un mes después de quitárselo a la persona.
     */
    boolean esAdmin(Long idUsuario);
}
