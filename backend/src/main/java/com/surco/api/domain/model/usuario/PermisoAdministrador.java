package com.surco.api.domain.model.usuario;

import com.surco.api.domain.model.exception.ReglaNegocioException;
import com.surco.api.domain.model.usuario.gateways.RepositorioUsuario;

/**
 * La regla de quién puede hacer lo que solo hace el equipo del proyecto.
 *
 * <p>Está en un solo lugar para que todos los casos de uso de administración la apliquen igual. Quién
 * es administrador se consulta en la base en cada petición y no se lleva dentro del token: los tokens
 * duran treinta días, así que un permiso guardado ahí seguiría valiendo un mes después de habérsele
 * quitado a la persona.
 */
public final class PermisoAdministrador {

    private PermisoAdministrador() {
    }

    /**
     * @param usuarios de donde sale si la cuenta es administradora
     * @param quien usuario autenticado, tomado del token; null si no hay sesión
     * @throws ReglaNegocioException si no hay sesión o la cuenta no es administradora
     */
    public static void exigir(RepositorioUsuario usuarios, Usuario quien) {
        if (quien == null || !usuarios.esAdmin(quien.id())) {
            throw new ReglaNegocioException(ReglaNegocioException.Tipo.SOLO_ADMINISTRADORES);
        }
    }
}
