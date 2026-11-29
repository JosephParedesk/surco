package com.surco.api.domain.model.catalogo;

import java.text.Normalizer;
import java.util.Locale;

/**
 * Deja un nombre de producto en una forma comparable: sin tildes, en minúscula, sin espacios de
 * sobra y en singular. Sirve para que "Papa", "papas" y "PAPÁ" sean el mismo producto.
 * La "ñ" se convierte en "n", de modo que "piña" y "pina" también son el mismo producto.
 */
public final class NormalizadorTexto {

    private NormalizadorTexto() {
    }

    /**
     * @param texto nombre tal como lo escribió el productor
     * @return el nombre normalizado; cadena vacía si el texto era nulo o solo espacios
     */
    public static String normalizar(String texto) {
        if (texto == null) {
            return "";
        }
        var sinTildes = Normalizer.normalize(texto.trim().toLowerCase(Locale.ROOT), Normalizer.Form.NFD)
            .replaceAll("\\p{M}", "");
        var limpio = sinTildes.replaceAll("[^a-z0-9 ]", " ").replaceAll("\\s+", " ").trim();
        return singularizar(limpio);
    }

    /** Singular sencillo del español: "papas" → "papa", "flores" → "flor". */
    private static String singularizar(String texto) {
        var palabras = texto.split(" ");
        var ultima = palabras[palabras.length - 1];
        if (ultima.length() > 4 && ultima.endsWith("es")) {
            ultima = ultima.substring(0, ultima.length() - 2);
        } else if (ultima.length() > 3 && ultima.endsWith("s")) {
            ultima = ultima.substring(0, ultima.length() - 1);
        }
        palabras[palabras.length - 1] = ultima;
        return String.join(" ", palabras);
    }
}
