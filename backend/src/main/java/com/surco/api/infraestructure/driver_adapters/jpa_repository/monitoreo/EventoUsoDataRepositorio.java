package com.surco.api.infraestructure.driver_adapters.jpa_repository.monitoreo;

import java.time.Instant;
import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

/**
 * Las cuentas del panel se hacen en la base de datos.
 *
 * <p>Traerse todos los eventos al servidor para contarlos en memoria funcionaría hoy, con pocos
 * datos, y dejaría de funcionar justo cuando el piloto empiece a tener uso de verdad.
 */
interface EventoUsoDataRepositorio extends JpaRepository<EventoUsoData, Long> {

    @Query(value = """
        SELECT COUNT(*), COUNT(DISTINCT dispositivo), COUNT(id_usuario)
        FROM evento_uso
        WHERE fecha >= :desde AND fecha < :hasta""", nativeQuery = true)
    List<Object[]> resumen(@Param("desde") Instant desde, @Param("hasta") Instant hasta);

    @Query(value = """
        SELECT tipo, COUNT(*)
        FROM evento_uso
        WHERE fecha >= :desde AND fecha < :hasta
        GROUP BY tipo
        ORDER BY COUNT(*) DESC""", nativeQuery = true)
    List<Object[]> porTipo(@Param("desde") Instant desde, @Param("hasta") Instant hasta);

    @Query(value = """
        SELECT p.nombre, COUNT(*)
        FROM evento_uso e JOIN producto p ON p.id_producto = e.id_producto
        WHERE e.tipo = :tipo AND e.fecha >= :desde AND e.fecha < :hasta
        GROUP BY p.nombre
        ORDER BY COUNT(*) DESC""", nativeQuery = true)
    List<Object[]> productos(@Param("tipo") String tipo, @Param("desde") Instant desde,
        @Param("hasta") Instant hasta);

    @Query(value = """
        SELECT detalle, COUNT(*)
        FROM evento_uso
        WHERE tipo = 'FILTRAR' AND detalle IS NOT NULL AND fecha >= :desde AND fecha < :hasta
        GROUP BY detalle
        ORDER BY COUNT(*) DESC""", nativeQuery = true)
    List<Object[]> filtros(@Param("desde") Instant desde, @Param("hasta") Instant hasta);

    @Query(value = """
        SELECT CAST(fecha AS DATE), COUNT(*)
        FROM evento_uso
        WHERE fecha >= :desde AND fecha < :hasta
        GROUP BY CAST(fecha AS DATE)
        ORDER BY CAST(fecha AS DATE)""", nativeQuery = true)
    List<Object[]> porDia(@Param("desde") Instant desde, @Param("hasta") Instant hasta);
}
