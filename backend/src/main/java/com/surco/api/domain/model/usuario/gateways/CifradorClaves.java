package com.surco.api.domain.model.usuario.gateways;

/**
 * Convierte la contraseña en lo que se guarda en la base de datos y la compara después.
 *
 * <p>Ojo con el nombre: la implementación (BCrypt) no cifra, calcula un resumen (hash) que no se puede
 * revertir, así que nadie, ni el equipo, puede recuperar una contraseña; solo ponerle una nueva. El
 * nombre se conserva porque así aparece en los diagramas UML entregados.
 */
public interface CifradorClaves {

    /**
     * @param clave contraseña en texto plano
     * @return el hash que se guarda en la base de datos
     */
    String encriptar(String clave);

    /**
     * @param clave contraseña que escribió el productor
     * @param claveHash hash guardado en la base de datos
     * @return true si la contraseña corresponde al hash
     */
    boolean coincide(String clave, String claveHash);
}
