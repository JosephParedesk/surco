package com.surco.api.infraestructure.driver_adapters.jpa_repository.monitoreo;

import java.time.Instant;
import java.util.List;

import org.springframework.data.domain.Limit;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

interface CalificacionDataRepositorio extends JpaRepository<CalificacionData, Long> {

    @Query(value = """
        SELECT funcionalidad, AVG(CAST(estrellas AS DOUBLE PRECISION)), COUNT(*)
        FROM calificacion
        WHERE fecha >= :desde AND fecha < :hasta
        GROUP BY funcionalidad
        ORDER BY COUNT(*) DESC""", nativeQuery = true)
    List<Object[]> promedios(@Param("desde") Instant desde, @Param("hasta") Instant hasta);

    List<CalificacionData> findByComentarioIsNotNullAndFechaGreaterThanEqualAndFechaLessThanOrderByFechaDesc(
        Instant desde, Instant hasta, Limit tope);
}
