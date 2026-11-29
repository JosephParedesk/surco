package com.surco.api.infraestructure.driver_adapters.jpa_repository.usuario;

import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

interface CuentaAccesoDataRepositorio extends JpaRepository<CuentaAccesoData, Long> {

    Optional<CuentaAccesoData> findByUsuarioTelefono(String telefono);

    /**
     * El resumen que ve el panel de administración, con el conteo de precios ya hecho en la base.
     *
     * <p>Contar en memoria exigiría traer todos los precios de todas las personas solo para saber
     * cuántos son.
     */
    @Query(value = """
        SELECT u.id_usuario, u.nombre, u.telefono, c.fecha_creacion, u.autorizacion_datos,
               u.politica_version, u.es_admin, COUNT(r.id_registro)
        FROM usuario u
        JOIN cuenta_acceso c ON c.id_usuario = u.id_usuario
        LEFT JOIN registro_precio r ON r.id_usuario = u.id_usuario
        GROUP BY u.id_usuario, u.nombre, u.telefono, c.fecha_creacion, u.autorizacion_datos,
                 u.politica_version, u.es_admin
        ORDER BY c.fecha_creacion DESC""", nativeQuery = true)
    List<Object[]> resumen();
}
