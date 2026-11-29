-- Catálogo inicial. Los id deben coincidir con lib/data/catalog.dart de la app.

INSERT INTO categoria (id_categoria, nombre, emoji) VALUES
    (1, 'Tubérculos', '🥔'),
    (2, 'Frutas', '🍓'),
    (3, 'Hortalizas', '🥕'),
    (4, 'Café y granos', '☕'),
    (5, 'Flores', '🌸');

INSERT INTO unidad (id_unidad, nombre_singular, nombre_plural) VALUES
    (1, 'kilo', 'kilos'),
    (2, 'libra', 'libras'),
    (3, 'canastilla', 'canastillas'),
    (4, 'bulto', 'bultos'),
    (5, 'arroba', 'arrobas');

INSERT INTO mercado (id_mercado, nombre, direccion) VALUES
    (1, 'Plaza de Mercado de Valle Alto', NULL),
    (2, 'Mercado Campesino del Parque', NULL),
    (3, 'Central de Abastos', NULL),
    (4, 'Acopio de la vereda', NULL);

INSERT INTO producto (id_producto, nombre, emoji, id_categoria, id_unidad_defecto) VALUES
    (1, 'Papa', '🥔', 1, 4),
    (2, 'Yuca', '🍠', 1, 4),
    (3, 'Arracacha', '🥕', 1, 4),
    (4, 'Café', '☕', 4, 5),
    (5, 'Maíz', '🌾', 4, 5),
    (6, 'Mazorca', '🌽', 4, 4),
    (7, 'Mora', '🫐', 2, 3),
    (8, 'Fresa', '🍓', 2, 3),
    (9, 'Tomate de árbol', '🍅', 2, 3),
    (10, 'Mango', '🥭', 2, 3),
    (11, 'Tomate', '🍅', 3, 3),
    (12, 'Cebolla', '🧅', 3, 4),
    (13, 'Zanahoria', '🥕', 3, 4),
    (14, 'Flores', '🌸', 5, 3),
    (15, 'Hortensia', '💐', 5, 3);
