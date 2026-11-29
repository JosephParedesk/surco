package com.surco.api.infraestructure.driver_adapters.jpa_repository.catalogo;

import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

/** Palabra conocida con la que se sugiere el emoji de un producto nuevo. */
@Entity
@Table(name = "palabra_emoji")
class PalabraEmojiData {

    @Id
    private String palabra;

    private String emoji;

    String getPalabra() {
        return palabra;
    }

    String getEmoji() {
        return emoji;
    }
}
