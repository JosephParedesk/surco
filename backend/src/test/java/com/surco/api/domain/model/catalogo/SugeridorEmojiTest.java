package com.surco.api.domain.model.catalogo;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.Map;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;

@DisplayName("Normalizar nombres y sugerir emoji (HU-14)")
class SugeridorEmojiTest {

    private static final Map<String, String> PALABRAS = Map.of(
        "papa", "🥔", "mazorca", "🌽", "tomate", "🍅", "mora", "🫐", "flor", "🌸", "aguacate", "🥑");

    @ParameterizedTest(name = "\"{0}\" se normaliza como \"{1}\"")
    @CsvSource({
        "Papa, papa",
        "PAPAS, papa",
        "  Tomate de Árbol , tomate de arbol",
        "Flores, flor",
        "Maíz, maiz",
        "Piña, pina",
        "arroz, arroz",
    })
    @DisplayName("el nombre se compara sin tildes, en minúscula y en singular")
    void normaliza(String escrito, String esperado) {
        assertThat(NormalizadorTexto.normalizar(escrito)).isEqualTo(esperado);
    }

    @ParameterizedTest(name = "\"{0}\" sugiere {1}")
    @CsvSource({
        "Papa, 🥔",                 // coincidencia exacta
        "papas, 🥔",                // plural
        "Papa criolla, 🥔",         // una palabra conocida dentro del nombre
        "Tomate de árbol, 🍅",      // prefiere la palabra conocida más larga
        "mazorka, 🌽",              // error de escritura
        "aguacate hass, 🥑",
        "quinua, 🥬",               // desconocido: usa el emoji de la categoría
    })
    @DisplayName("sugiere el emoji por parecido y cae en el de la categoría cuando no conoce la palabra")
    void sugiere(String nombre, String esperado) {
        assertThat(SugeridorEmoji.sugerir(nombre, PALABRAS, "🥬")).isEqualTo(esperado);
    }

    @Test
    @DisplayName("sin palabras conocidas siempre devuelve el emoji de la categoría")
    void sinPalabras() {
        assertThat(SugeridorEmoji.sugerir("lo que sea", Map.of(), "🌱")).isEqualTo("🌱");
    }
}
