package com.surco.api.infraestructure.mantenimiento;

import org.springframework.context.annotation.Configuration;
import org.springframework.scheduling.annotation.EnableScheduling;

/** Prende el programador de tareas, que es lo único que necesita {@link MantenerDespierto}. */
@Configuration
@EnableScheduling
class ConfiguracionTareas {
}
