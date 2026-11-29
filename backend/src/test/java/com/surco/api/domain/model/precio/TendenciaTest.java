package com.surco.api.domain.model.precio;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;

@DisplayName("Tendencia (HU-04)")
class TendenciaTest {

    @ParameterizedTest(name = "precio {0} frente a anterior {1} → {2}")
    @CsvSource(nullValues = "null", value = {
        "40000, 38000, SUBE",
        "35000, 38000, BAJA",
        "38000, 38000, IGUAL",
        "38000, null,  IGUAL",
    })
    void calculaLaTendenciaContraElPrecioAnterior(int precio, Integer anterior, Tendencia esperada) {
        assertThat(Tendencia.calcular(precio, anterior)).isEqualTo(esperada);
    }
}
