package com.surco.api;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

// EnableScheduling: para el barrido de los intentos fallidos viejos (IntentosEnMemoria).
@EnableScheduling
@SpringBootApplication
public class AplicacionSurco {

	public static void main(String[] args) {
		SpringApplication.run(AplicacionSurco.class, args);
	}

}
