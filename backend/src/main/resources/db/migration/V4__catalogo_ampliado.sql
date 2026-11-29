-- Catálogo ampliado: el de la V2 tenía 15 productos, que alcanzaban para probar la app pero no
-- para que un productor encontrara lo que vende sin tener que crearlo a mano (HU-14).
--
-- Los 37 productos que se agregan son los que tienen dibujo propio en assets/iconos/, así que
-- todos entran a la app con su icono y no con la figura genérica de su categoría.
--
-- Los id los asigna la base de datos (columna de identidad desde la V3): no se fijan a mano para
-- no chocar con los productos que la comunidad haya creado desde la app.

-- Caña, plátano y otros cultivos que no son tubérculo, fruta, hortaliza, grano ni flor.
INSERT INTO categoria (id_categoria, nombre, emoji) VALUES
    (6, 'Otros cultivos', '🌱');

-- Las flores se venden por ramo y los huevos y algunas frutas por docena.
INSERT INTO unidad (id_unidad, nombre_singular, nombre_plural) VALUES
    (6, 'docena', 'docenas'),
    (7, 'ramo', 'ramos');

-- Mercados donde también se vende la cosecha de la región. POR CONFIRMAR en el taller con los
-- productores: ellos dirán cuáles usan de verdad y cuáles sobran.
INSERT INTO mercado (id_mercado, nombre, direccion) VALUES
    (5, 'Plaza de Mercado de Loma Verde', NULL),
    (6, 'Plaza de Mercado de Río Claro', NULL),
    (7, 'Corabastos (Bogotá)', NULL),
    (8, 'Venta en la finca', NULL);

-- Frutas
INSERT INTO producto (nombre, nombre_normalizado, emoji, id_categoria, id_unidad_defecto) VALUES
    ('Aguacate',   'aguacate',   '🥑', 2, 3),
    ('Banano',     'banano',     '🍌', 2, 4),
    ('Curuba',     'curuba',     '🥝', 2, 3),
    ('Granadilla', 'granadilla', '🥝', 2, 3),
    ('Guayaba',    'guayaba',    '🍐', 2, 3),
    ('Limón',      'limon',      '🍋', 2, 3),
    ('Lulo',       'lulo',       '🍊', 2, 3),
    ('Mandarina',  'mandarina',  '🍊', 2, 3),
    ('Maracuyá',   'maracuya',   '🥝', 2, 3),
    ('Naranja',    'naranja',    '🍊', 2, 4),
    ('Papaya',     'papaya',     '🍈', 2, 1),
    ('Piña',       'pina',       '🍍', 2, 3),
    ('Sandía',     'sandia',     '🍉', 2, 1),
    ('Uchuva',     'uchuva',     '🍊', 2, 3);

-- Hortalizas
INSERT INTO producto (nombre, nombre_normalizado, emoji, id_categoria, id_unidad_defecto) VALUES
    ('Ahuyama',    'ahuyama',    '🎃', 3, 4),
    ('Ajo',        'ajo',        '🧄', 3, 1),
    ('Arveja',     'arveja',     '🫛', 3, 4),
    ('Berenjena',  'berenjena',  '🍆', 3, 1),
    ('Brócoli',    'brocoli',    '🥦', 3, 3),
    ('Champiñón',  'champinon',  '🍄', 3, 1),
    ('Cilantro',   'cilantro',   '🌿', 3, 3),
    ('Espinaca',   'espinaca',   '🥬', 3, 3),
    ('Habichuela', 'habichuela', '🫛', 3, 1),
    ('Lechuga',    'lechuga',    '🥬', 3, 3),
    ('Pepino',     'pepino',     '🥒', 3, 3),
    ('Pimentón',   'pimenton',   '🫑', 3, 3),
    ('Repollo',    'repollo',    '🥬', 3, 3);

-- Café y granos
INSERT INTO producto (nombre, nombre_normalizado, emoji, id_categoria, id_unidad_defecto) VALUES
    ('Frijol', 'frijol', '🫘', 4, 5);

-- Flores: Valle Alto y la región son zona de flores, y se venden por ramo.
INSERT INTO producto (nombre, nombre_normalizado, emoji, id_categoria, id_unidad_defecto) VALUES
    ('Astromelia', 'astromelia', '💐', 5, 7),
    ('Clavel',     'clavel',     '🌷', 5, 7),
    ('Crisantemo', 'crisantemo', '🌼', 5, 7),
    ('Gerbera',    'gerbera',    '🌻', 5, 7),
    ('Girasol',    'girasol',    '🌻', 5, 7),
    ('Lirio',      'lirio',      '🌷', 5, 7),
    ('Margarita',  'margarita',  '🌼', 5, 7),
    ('Rosa',       'rosa',       '🌹', 5, 7);

-- Otros cultivos
INSERT INTO producto (nombre, nombre_normalizado, emoji, id_categoria, id_unidad_defecto) VALUES
    ('Caña de azúcar', 'cana de azucar', '🎋', 6, 4);

-- Más palabras para sugerir el emoji de un producto nuevo (HU-14). Con 70 palabras, la mitad de
-- los productos que escribía un productor caía en la figura genérica de la categoría; con estas
-- quedan cubiertos los cultivos de la región, los nombres regionales (guatila, cidra, chachafruto)
-- y las flores que se cultivan en la sabana.
INSERT INTO palabra_emoji (palabra, emoji) VALUES
    -- Hortalizas y verduras
    ('habichuela', '🫛'), ('lenteja', '🫘'), ('garbanzo', '🫘'), ('soya', '🫘'), ('apio', '🥬'),
    ('remolacha', '🥕'), ('rabano', '🥕'), ('nabo', '🥕'), ('calabacin', '🥒'), ('zapallo', '🎃'),
    ('guatila', '🥒'), ('cidra', '🥒'), ('chachafruto', '🫘'), ('cubio', '🥔'), ('ibia', '🥔'),
    ('ruba', '🥔'), ('criolla', '🥔'), ('sagu', '🥔'), ('name', '🍠'), ('malanga', '🍠'),
    -- Frutas
    ('uchuva', '🍊'), ('guayaba', '🍐'), ('feijoa', '🥝'), ('gulupa', '🥝'), ('pitahaya', '🥝'),
    ('durazno', '🍑'), ('ciruela', '🍑'), ('breva', '🍇'), ('higo', '🍇'), ('guanabana', '🍈'),
    ('chirimoya', '🍈'), ('zapote', '🍈'), ('nispero', '🍈'), ('tamarindo', '🥜'), ('borojo', '🥥'),
    ('araza', '🥝'), ('mangostino', '🍈'), ('tomate de arbol', '🍅'), ('cholupa', '🥝'),
    ('badea', '🍈'),
    -- Hierbas y aromáticas
    ('perejil', '🌿'), ('tomillo', '🌿'), ('romero', '🌿'), ('oregano', '🌿'), ('albahaca', '🌿'),
    ('laurel', '🌿'), ('ruda', '🌿'), ('manzanilla', '🌿'), ('yerbabuena', '🌿'),
    ('hierbabuena', '🌿'), ('limonaria', '🌿'), ('citronela', '🌿'), ('jengibre', '🌿'),
    ('curcuma', '🌿'), ('sabila', '🌿'),
    -- Flores
    ('astromelia', '💐'), ('alstroemeria', '💐'), ('crisantemo', '🌼'), ('pompon', '🌼'),
    ('margarita', '🌼'), ('gerbera', '🌻'), ('lirio', '🌷'), ('tulipan', '🌷'), ('orquidea', '🌸'),
    ('anturio', '🌺'), ('heliconia', '🌺'), ('gladiolo', '🌷'), ('begonia', '🌸'),
    ('geranio', '🌸'), ('azucena', '🌷'), ('ramo', '💐'),
    -- Granos y otros cultivos
    ('quinua', '🌾'), ('cebada', '🌾'), ('avena', '🌾'), ('sorgo', '🌾'), ('ajonjoli', '🌾'),
    ('cana de azucar', '🎋'), ('guadua', '🎋'), ('bambu', '🎋'), ('nuez', '🥜'),
    ('macadamia', '🥜'), ('almendra', '🥜'), ('lulo de perro', '🍊'), ('mortino', '🫐'),
    ('agraz', '🫐'), ('arandano', '🫐');
