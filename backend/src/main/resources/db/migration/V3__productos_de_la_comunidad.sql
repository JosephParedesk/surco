-- HU-14: los productores pueden agregar productos que no estén en la lista.
-- El nombre normalizado (sin tildes, en minúscula y en singular) evita duplicados como
-- "Papa", "papas" y "PAPA".

ALTER TABLE producto ADD COLUMN nombre_normalizado VARCHAR(60);
ALTER TABLE producto ADD COLUMN creado_por BIGINT;
ALTER TABLE producto ADD COLUMN fecha_creacion TIMESTAMP(6);

UPDATE producto SET nombre_normalizado = 'papa' WHERE id_producto = 1;
UPDATE producto SET nombre_normalizado = 'yuca' WHERE id_producto = 2;
UPDATE producto SET nombre_normalizado = 'arracacha' WHERE id_producto = 3;
UPDATE producto SET nombre_normalizado = 'cafe' WHERE id_producto = 4;
UPDATE producto SET nombre_normalizado = 'maiz' WHERE id_producto = 5;
UPDATE producto SET nombre_normalizado = 'mazorca' WHERE id_producto = 6;
UPDATE producto SET nombre_normalizado = 'mora' WHERE id_producto = 7;
UPDATE producto SET nombre_normalizado = 'fresa' WHERE id_producto = 8;
UPDATE producto SET nombre_normalizado = 'tomate de arbol' WHERE id_producto = 9;
UPDATE producto SET nombre_normalizado = 'mango' WHERE id_producto = 10;
UPDATE producto SET nombre_normalizado = 'tomate' WHERE id_producto = 11;
UPDATE producto SET nombre_normalizado = 'cebolla' WHERE id_producto = 12;
UPDATE producto SET nombre_normalizado = 'zanahoria' WHERE id_producto = 13;
UPDATE producto SET nombre_normalizado = 'flor' WHERE id_producto = 14;
UPDATE producto SET nombre_normalizado = 'hortensia' WHERE id_producto = 15;

ALTER TABLE producto ALTER COLUMN nombre_normalizado SET NOT NULL;

-- Desde aquí los productos nuevos los numera la base de datos; los 15 iniciales conservan su id.
-- Hay que mover el contador a mano: la V2 insertó los ids 1 al 15 a dedo y la base no se entera,
-- así que si no se corre esto el primer producto que cree un productor chocaría con la papa.
ALTER TABLE producto ALTER COLUMN id_producto RESTART WITH 16;

ALTER TABLE producto ADD CONSTRAINT uk_producto_nombre_normalizado UNIQUE (nombre_normalizado);
ALTER TABLE producto ADD CONSTRAINT fk_producto_creador FOREIGN KEY (creado_por) REFERENCES usuario (id_usuario);

-- Palabras con las que se sugiere el emoji de un producto nuevo (HU-14, opción "sugerir y dejar cambiar").
CREATE TABLE palabra_emoji (
    palabra VARCHAR(40)  NOT NULL PRIMARY KEY,
    emoji   VARCHAR(16)  NOT NULL
);

INSERT INTO palabra_emoji (palabra, emoji) VALUES
    ('papa', '🥔'), ('yuca', '🍠'), ('batata', '🍠'), ('arracacha', '🥕'), ('zanahoria', '🥕'),
    ('cebolla', '🧅'), ('ajo', '🧄'), ('tomate', '🍅'), ('maiz', '🌽'), ('mazorca', '🌽'),
    ('cafe', '☕'), ('arroz', '🌾'), ('trigo', '🌾'), ('frijol', '🫘'), ('arveja', '🫛'),
    ('haba', '🫛'), ('lechuga', '🥬'), ('repollo', '🥬'), ('acelga', '🥬'), ('espinaca', '🥬'),
    ('brocoli', '🥦'), ('coliflor', '🥦'), ('pimenton', '🫑'), ('aji', '🌶️'), ('chile', '🌶️'),
    ('aguacate', '🥑'), ('platano', '🍌'), ('banano', '🍌'), ('fresa', '🍓'), ('mora', '🫐'),
    ('uva', '🍇'), ('naranja', '🍊'), ('mandarina', '🍊'), ('lulo', '🍊'), ('limon', '🍋'),
    ('manzana', '🍎'), ('pera', '🍐'), ('mango', '🥭'), ('pina', '🍍'), ('sandia', '🍉'),
    ('melon', '🍈'), ('papaya', '🍈'), ('coco', '🥥'), ('kiwi', '🥝'), ('curuba', '🥝'),
    ('granadilla', '🥝'), ('maracuya', '🥝'), ('flor', '🌸'), ('hortensia', '💐'), ('rosa', '🌹'),
    ('girasol', '🌻'), ('clavel', '🌷'), ('huevo', '🥚'), ('queso', '🧀'), ('leche', '🥛'),
    ('pollo', '🐔'), ('gallina', '🐔'), ('pescado', '🐟'), ('miel', '🍯'), ('panela', '🍯'),
    ('cana', '🎋'), ('champinon', '🍄'), ('calabaza', '🎃'), ('ahuyama', '🎃'), ('pepino', '🥒'),
    ('berenjena', '🍆'), ('cilantro', '🌿'), ('hierba', '🌿'), ('mani', '🥜'), ('cacao', '🍫');
