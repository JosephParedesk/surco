package com.surco.api.infraestructure.driver_adapters.avisos;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.Instant;
import java.util.List;
import java.util.Map;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import com.surco.api.domain.model.catalogo.Catalogo;
import com.surco.api.domain.model.catalogo.Mercado;
import com.surco.api.domain.model.catalogo.Producto;
import com.surco.api.domain.model.catalogo.Unidad;
import com.surco.api.domain.model.precio.RegistroPrecio;
import com.surco.api.domain.model.precio.Tendencia;

@DisplayName("El aviso que le llega al celular (HU-13)")
class AvisoDePrecioTest {

    private static final Instant AHORA = Instant.parse("2026-10-11T15:20:00Z");

    private static final Catalogo CATALOGO = new Catalogo(
        List.of(),
        List.of(new Unidad(4L, "bulto", "bultos")),
        List.of(new Mercado(1L, "Plaza de Mercado de Valle Alto", null)),
        List.of(new Producto(6L, "Papa", "papa", "🥔", 1L, 4L, null)),
        Map.of());

    private static RegistroPrecio precio(Long idProducto, int valor) {
        return new RegistroPrecio(9L, idProducto, 1L, 7L, 4L, valor, Tendencia.SUBE, AHORA);
    }

    @Test
    @DisplayName("se entiende leyéndolo en la pantalla de bloqueo, sin abrir la aplicación")
    void seEntiendeSinAbrirLaAplicacion() {
        var aviso = AvisoDePrecio.de(precio(6L, 95000), CATALOGO);

        assertThat(aviso.titulo()).isEqualTo("Nuevo precio de papa");
        assertThat(aviso.cuerpo()).isEqualTo("$95.000 por bulto en Plaza de Mercado de Valle Alto");
    }

    @Test
    @DisplayName("va al tema del producto, que es el mismo al que se suscribe la aplicación")
    void vaAlTemaDelProducto() {
        assertThat(AvisoDePrecio.de(precio(6L, 95000), CATALOGO).tema()).isEqualTo("producto-6");
        assertThat(AvisoDePrecio.temaDe(15L)).isEqualTo("producto-15");
    }

    @Test
    @DisplayName("lleva quién lo reportó, para que a esa persona la aplicación no le avise de lo suyo")
    void llevaQuienLoReporto() {
        var aviso = AvisoDePrecio.de(precio(6L, 95000), CATALOGO);

        assertThat(aviso.datos()).containsEntry("idAutor", "7").containsEntry("idProducto", "6");
    }

    @Test
    @DisplayName("un producto que ya no está en el catálogo no genera aviso, en vez de uno vacío")
    void productoDesconocidoNoGeneraAviso() {
        assertThat(AvisoDePrecio.de(precio(999L, 95000), CATALOGO)).isNull();
    }

    @Test
    @DisplayName("los pesos se escriben como en la aplicación")
    void losPesosSeEscribenIgualQueEnLaAplicacion() {
        assertThat(AvisoDePrecio.enPesos(950)).isEqualTo("$950");
        assertThat(AvisoDePrecio.enPesos(95000)).isEqualTo("$95.000");
        assertThat(AvisoDePrecio.enPesos(1250000)).isEqualTo("$1.250.000");
    }
}
