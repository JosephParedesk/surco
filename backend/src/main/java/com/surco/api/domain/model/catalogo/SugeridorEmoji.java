package com.surco.api.domain.model.catalogo;

import java.util.Map;
import java.util.Optional;

/**
 * Propone el emoji de un producto nuevo a partir de su nombre (HU-14).
 *
 * <p>El orden de las reglas va de lo más seguro a lo más arriesgado:
 * <ol>
 *   <li>el nombre completo coincide con una palabra conocida ("papa" → 🥔);</li>
 *   <li>alguna palabra del nombre es conocida, prefiriendo la más larga
 *       ("tomate de árbol" → 🍅, "papa criolla" → 🥔);</li>
 *   <li>alguna palabra se parece a una conocida, tolerando errores de escritura
 *       ("mazorka" → 🌽);</li>
 *   <li>si nada coincide, el emoji de la categoría que eligió el productor.</li>
 * </ol>
 *
 * <p>Es una sugerencia: el productor siempre puede cambiarla.
 */
public final class SugeridorEmoji {

    private SugeridorEmoji() {
    }

    /**
     * @param nombre nombre escrito por el productor (se normaliza internamente)
     * @param palabras palabras conocidas y su emoji, tal como están en la tabla {@code palabra_emoji}
     * @param emojiCategoria emoji de la categoría elegida, que se usa cuando nada coincide
     * @return el emoji sugerido; nunca es nulo
     */
    public static String sugerir(String nombre, Map<String, String> palabras, String emojiCategoria) {
        var normalizado = NormalizadorTexto.normalizar(nombre);
        if (normalizado.isEmpty() || palabras.isEmpty()) {
            return emojiCategoria;
        }
        var exacto = palabras.get(normalizado);
        if (exacto != null) {
            return exacto;
        }

        String mejor = null;
        var largoMejor = 0;
        for (var palabra : normalizado.split(" ")) {
            var emoji = palabras.get(palabra);
            if (emoji != null && palabra.length() > largoMejor) {
                mejor = emoji;
                largoMejor = palabra.length();
            }
        }
        if (mejor != null) {
            return mejor;
        }

        return porParecido(normalizado, palabras).orElse(emojiCategoria);
    }

    /** Busca una palabra conocida a uno o dos errores de distancia, para tolerar la escritura. */
    private static Optional<String> porParecido(String normalizado, Map<String, String> palabras) {
        for (var palabra : normalizado.split(" ")) {
            var tolerancia = palabra.length() >= 6 ? 2 : palabra.length() >= 4 ? 1 : 0;
            if (tolerancia == 0) {
                continue;
            }
            for (var conocida : palabras.entrySet()) {
                if (Math.abs(conocida.getKey().length() - palabra.length()) <= tolerancia
                    && distancia(palabra, conocida.getKey()) <= tolerancia) {
                    return Optional.of(conocida.getValue());
                }
            }
        }
        return Optional.empty();
    }

    /** Distancia de edición (Levenshtein): cuántos cambios de letra separan dos palabras. */
    static int distancia(String a, String b) {
        var fila = new int[b.length() + 1];
        for (var j = 0; j <= b.length(); j++) {
            fila[j] = j;
        }
        for (var i = 1; i <= a.length(); i++) {
            var anterior = fila[0];
            fila[0] = i;
            for (var j = 1; j <= b.length(); j++) {
                var temporal = fila[j];
                var costo = a.charAt(i - 1) == b.charAt(j - 1) ? 0 : 1;
                fila[j] = Math.min(Math.min(fila[j] + 1, fila[j - 1] + 1), anterior + costo);
                anterior = temporal;
            }
        }
        return fila[b.length()];
    }
}
