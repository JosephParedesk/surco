package com.surco.api.application.config;

import java.time.Clock;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import com.surco.api.domain.model.catalogo.gateways.RepositorioCatalogo;
import com.surco.api.domain.model.monitoreo.gateways.RepositorioMonitoreo;
import com.surco.api.domain.model.precio.gateways.AvisadorDePrecios;
import com.surco.api.domain.model.precio.gateways.RepositorioRegistroPrecio;
import com.surco.api.domain.model.usuario.gateways.RepositorioCuentaAcceso;
import com.surco.api.domain.model.usuario.gateways.CifradorClaves;
import com.surco.api.domain.model.usuario.gateways.GeneradorToken;
import com.surco.api.domain.model.usuario.gateways.RepositorioIntentos;
import com.surco.api.domain.model.usuario.gateways.RepositorioUsuario;
import com.surco.api.domain.usecase.catalogo.CasoUsoConsultarCatalogo;
import com.surco.api.domain.usecase.catalogo.CasoUsoCrearProducto;
import com.surco.api.domain.usecase.monitoreo.CasoUsoCalificar;
import com.surco.api.domain.usecase.monitoreo.CasoUsoConsultarMetricas;
import com.surco.api.domain.usecase.monitoreo.CasoUsoRegistrarEventos;
import com.surco.api.domain.usecase.precio.CasoUsoBorrarPrecio;
import com.surco.api.domain.usecase.precio.CasoUsoBorrarPrecioDeCualquiera;
import com.surco.api.domain.usecase.precio.CasoUsoConsultarPrecios;
import com.surco.api.domain.usecase.precio.CasoUsoCorregirPrecio;
import com.surco.api.domain.usecase.precio.CasoUsoRegistrarPrecio;
import com.surco.api.domain.usecase.usuario.CasoUsoCrearCuenta;
import com.surco.api.domain.usecase.usuario.CasoUsoCrearCuentaDeProductor;
import com.surco.api.domain.usecase.usuario.CasoUsoListarCuentas;
import com.surco.api.domain.usecase.usuario.CasoUsoRestablecerClave;
import com.surco.api.domain.usecase.usuario.CasoUsoIniciarSesion;

/**
 * Registra los casos de uso como beans. El dominio no conoce Spring: aquí se le entregan las implementaciones de
 * sus gateways, que viven en la infraestructura.
 */
@Configuration
public class ConfiguracionCasosDeUso {

    @Bean
    Clock reloj() {
        return Clock.systemUTC();
    }

    /**
     * @param abierto si cualquiera puede crearse una cuenta. En el piloto es false: las crea el
     *     equipo en los talleres. Se cambia con APP_REGISTRO_ABIERTO sin tocar el código.
     */
    @Bean
    CasoUsoCrearCuenta casoUsoCrearCuenta(RepositorioCuentaAcceso cuentas, CifradorClaves cifrador,
            GeneradorToken tokens, Clock reloj, @Value("${app.registro.abierto:false}") boolean abierto) {
        return new CasoUsoCrearCuenta(cuentas, cifrador, tokens, reloj, abierto);
    }

    @Bean
    CasoUsoCrearCuentaDeProductor casoUsoCrearCuentaDeProductor(RepositorioCuentaAcceso cuentas,
            RepositorioUsuario usuarios, CifradorClaves cifrador, Clock reloj) {
        return new CasoUsoCrearCuentaDeProductor(cuentas, usuarios, cifrador, reloj);
    }

    @Bean
    CasoUsoListarCuentas casoUsoListarCuentas(RepositorioCuentaAcceso cuentas, RepositorioUsuario usuarios) {
        return new CasoUsoListarCuentas(cuentas, usuarios);
    }

    @Bean
    CasoUsoRestablecerClave casoUsoRestablecerClave(RepositorioCuentaAcceso cuentas,
            RepositorioUsuario usuarios, RepositorioIntentos intentos, CifradorClaves cifrador) {
        return new CasoUsoRestablecerClave(cuentas, usuarios, intentos, cifrador);
    }

    @Bean
    CasoUsoBorrarPrecioDeCualquiera casoUsoBorrarPrecioDeCualquiera(RepositorioRegistroPrecio registros,
            RepositorioUsuario usuarios) {
        return new CasoUsoBorrarPrecioDeCualquiera(registros, usuarios);
    }

    @Bean
    CasoUsoIniciarSesion casoUsoIniciarSesion(RepositorioCuentaAcceso cuentas, CifradorClaves cifrador,
            GeneradorToken tokens, RepositorioIntentos intentos, Clock reloj) {
        return new CasoUsoIniciarSesion(cuentas, cifrador, tokens, intentos, reloj);
    }

    @Bean
    CasoUsoRegistrarPrecio casoUsoRegistrarPrecio(RepositorioRegistroPrecio registros, AvisadorDePrecios avisos,
            Clock reloj) {
        return new CasoUsoRegistrarPrecio(registros, avisos, reloj);
    }

    @Bean
    CasoUsoConsultarPrecios casoUsoConsultarPrecios(RepositorioRegistroPrecio registros, RepositorioUsuario usuarios) {
        return new CasoUsoConsultarPrecios(registros, usuarios);
    }

    @Bean
    CasoUsoCorregirPrecio casoUsoCorregirPrecio(RepositorioRegistroPrecio registros) {
        return new CasoUsoCorregirPrecio(registros);
    }

    @Bean
    CasoUsoBorrarPrecio casoUsoBorrarPrecio(RepositorioRegistroPrecio registros) {
        return new CasoUsoBorrarPrecio(registros);
    }

    @Bean
    CasoUsoConsultarCatalogo casoUsoConsultarCatalogo(RepositorioCatalogo catalogo) {
        return new CasoUsoConsultarCatalogo(catalogo);
    }

    @Bean
    CasoUsoCrearProducto casoUsoCrearProducto(RepositorioCatalogo catalogo) {
        return new CasoUsoCrearProducto(catalogo);
    }

    @Bean
    CasoUsoRegistrarEventos casoUsoRegistrarEventos(RepositorioMonitoreo monitoreo, Clock reloj) {
        return new CasoUsoRegistrarEventos(monitoreo, reloj);
    }

    @Bean
    CasoUsoCalificar casoUsoCalificar(RepositorioMonitoreo monitoreo) {
        return new CasoUsoCalificar(monitoreo);
    }

    @Bean
    CasoUsoConsultarMetricas casoUsoConsultarMetricas(RepositorioMonitoreo monitoreo, RepositorioUsuario usuarios) {
        return new CasoUsoConsultarMetricas(monitoreo, usuarios);
    }
}
