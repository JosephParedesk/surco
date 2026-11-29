# Diccionario de datos

Base de datos `surco` (PostgreSQL, codificación `UTF8`). Corresponde al modelo entidad-relación
normalizado en tercera forma normal de la Figura 1 de la monografía. El esquema se crea y versiona con Flyway:
`backend/src/main/resources/db/migration/V1__esquema.sql` (tablas) y `V2__catalogo.sql` (catálogo inicial).

Convenciones: `PK` llave primaria, `FK` llave foránea, `UK` valor único, `NN` no admite nulos.

## 1. usuario
Productor que consulta y registra precios.

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| id_usuario | BIGINT | PK, autoincremental | Identificador interno |
| nombre | VARCHAR(100) | NN | Nombre que se muestra junto a los precios reportados |
| telefono | VARCHAR(15) | NN, UK (`uk_usuario_telefono`) | Celular con el que inicia sesión; 10 dígitos que empiezan por 3 |
| autorizacion_datos | BOOLEAN | NN, por defecto falso | HU-09: si autorizó el tratamiento de sus datos personales |
| fecha_autorizacion | DATETIME(6) | admite nulos | Cuándo autorizó, en UTC |
| politica_version | VARCHAR(20) | admite nulos | Versión de la política que aceptó, por ejemplo `2026-10` |

> Las tres últimas columnas son la constancia que exige la Ley 1581 de 2012: no basta con mostrar el aviso, hay que
> poder demostrar quién autorizó, cuándo y qué texto aceptó. Las cuentas anteriores a la HU-09 —las de prueba y las de
> la carga de demostración— quedaron sin autorización, que es la verdad; las del piloto nacen todas con ella porque el
> servidor no deja crear una cuenta sin autorizar.

## 2. cuenta_acceso
Credenciales, separadas del perfil por seguridad. Relación 1 a 1 con `usuario`.

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| id_usuario | BIGINT | PK, FK → usuario | Dueño de la cuenta |
| clave_hash | VARCHAR(100) | NN | Contraseña cifrada con BCrypt; nunca se guarda en texto plano |
| fecha_creacion | DATETIME(6) | NN | Fecha y hora de creación, en UTC |

## 3. categoria
Agrupa productos para filtrarlos en la app.

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| id_categoria | BIGINT | PK | Identificador (fijo, definido en el catálogo) |
| nombre | VARCHAR(60) | NN | Tubérculos, Frutas, Hortalizas, Café y granos, Flores, Otros cultivos |
| emoji | VARCHAR(16) | NN | Ícono que se muestra en los filtros |

## 4. unidad
Medida en que se vende un producto.

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| id_unidad | BIGINT | PK | Identificador (fijo) |
| nombre_singular | VARCHAR(40) | NN | kilo, libra, canastilla, bulto, arroba, docena, ramo |
| nombre_plural | VARCHAR(40) | NN | kilos, libras, canastillas, bultos, arrobas, docenas, ramos |

## 5. mercado
Plaza o punto de venta de Valle Alto.

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| id_mercado | BIGINT | PK | Identificador (fijo) |
| nombre | VARCHAR(100) | NN | Las ocho plazas y puntos de venta de la lista de abajo |
| direccion | VARCHAR(150) | admite nulos | Dirección del mercado; pendiente de levantar con la comunidad |

## 6. producto
Producto agropecuario del catálogo.

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| id_producto | BIGINT | PK, autoincremental | Identificador; los 15 iniciales conservan del 1 al 15 |
| nombre | VARCHAR(60) | NN | Papa, Yuca, Café, Mazorca, Mora... |
| emoji | VARCHAR(16) | NN | Ícono que se muestra en la app |
| id_categoria | BIGINT | NN, FK → categoria | Categoría a la que pertenece |
| id_unidad_defecto | BIGINT | NN, FK → unidad | Unidad en que suele venderse; la app la propone al registrar |
| nombre_normalizado | VARCHAR(60) | NN, UK (`uk_producto_nombre_normalizado`) | Nombre sin tildes, en minúscula y en singular; evita duplicados como "Papa", "papas" y "PAPA" |
| creado_por | BIGINT | FK → usuario, admite nulos | Productor que agregó el producto (HU-14); nulo en los 52 del catálogo que trae el sistema |
| fecha_creacion | DATETIME(6) | admite nulos | Cuándo se agregó |

## 6.1 palabra_emoji
Palabras conocidas con las que se sugiere el emoji de un producto nuevo (HU-14).

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| palabra | VARCHAR(40) | PK | Palabra normalizada (papa, mora, flor, ...) |
| emoji | VARCHAR(16) | NN | Emoji que se propone cuando el nombre coincide o se le parece |

## 7. registro_precio
Precio reportado por un productor. Es la tabla que crece con el uso.

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| id_registro | BIGINT | PK, autoincremental | Identificador del reporte |
| id_producto | BIGINT | NN, FK → producto | Producto vendido |
| id_mercado | BIGINT | NN, FK → mercado | Mercado donde se vendió |
| id_usuario | BIGINT | NN, FK → usuario | Productor que reportó; se toma del token, no del cliente |
| id_unidad | BIGINT | NN, FK → unidad | Unidad de venta |
| precio | INT | NN, CHECK `precio > 0` | Valor en pesos colombianos por unidad |
| tendencia | VARCHAR(5) | NN | `SUBE`, `BAJA` o `IGUAL` frente al precio anterior del mismo producto, mercado y unidad |
| fecha_registro | DATETIME(6) | NN | Fecha y hora del reporte, en UTC; la app la muestra en hora local |

Índices: `ix_registro_producto_fecha (id_producto, fecha_registro)` para el historial de un producto y
`ix_registro_fecha (fecha_registro)` para la consulta general.

## 8. flyway_schema_history
Tabla que crea Flyway para registrar qué migraciones se aplicaron. No se modifica a mano.

## Catálogo que trae el sistema

| Categorías | Unidades | Mercados |
|---|---|---|
| 1 Tubérculos · 2 Frutas · 3 Hortalizas · 4 Café y granos · 5 Flores · 6 Otros cultivos | 1 kilo · 2 libra · 3 canastilla · 4 bulto · 5 arroba · 6 docena · 7 ramo | 1 Plaza de Mercado de Valle Alto · 2 Mercado Campesino del Parque · 3 Central de Abastos · 4 Acopio de la vereda · 8 Venta en la finca |

**Productos (52).** Los quince primeros son de la V2 y conservan el id del 1 al 15: Papa, Yuca, Arracacha, Café,
Maíz, Mazorca, Mora, Fresa, Tomate de árbol, Mango, Tomate, Cebolla, Zanahoria, Flores, Hortensia.

La V4 agrega 37 más, que son los que tienen dibujo propio en `assets/iconos/`, de modo que todos entran a la app con
su icono y no con la figura genérica de su categoría:

- **Frutas**: Aguacate, Banano, Curuba, Granadilla, Guayaba, Limón, Lulo, Mandarina, Maracuyá, Naranja, Papaya,
  Piña, Sandía, Uchuva.
- **Hortalizas**: Ahuyama, Ajo, Arveja, Berenjena, Brócoli, Champiñón, Cilantro, Espinaca, Habichuela, Lechuga,
  Pepino, Pimentón, Repollo.
- **Café y granos**: Frijol.
- **Flores**: Astromelia, Clavel, Crisantemo, Gerbera, Girasol, Lirio, Margarita, Rosa.
- **Otros cultivos**: Caña de azúcar.

Los id de esos 37 los asigna la base de datos y no se fijan en la migración, para no chocar con los productos que la
comunidad haya creado desde la app.

**Palabras para sugerir emoji (`palabra_emoji`): 156.** Las 70 de la V3 más 86 de la V4, que cubren los nombres
regionales (guatila, cidra, chachafruto, cubio, ibia), las hierbas aromáticas, las flores de la sabana y los granos.

> **Solo mercados de Valle Alto.** La V4 había agregado cuatro puntos de venta "por confirmar": Loma Verde, Río Claro,
> Corabastos (Bogotá) y la venta en la finca. La **V6** eliminó los tres primeros, que quedan fuera del municipio, y
> con ellos los precios de demostración que los usaban. La venta en la finca se queda, porque es la finca del
> productor, aquí mismo. Quedan cinco puntos de venta, con los id 1, 2, 3, 4 y 8.

> Desde la HU-14 la app ya no tiene el catálogo fijo: lo pide a `GET /api/catalogo`. Los productos que agregan los
> productores se guardan aquí con `creado_por` y quedan disponibles para toda la comunidad.

## Datos personales y Ley 1581 de 2012

Los únicos datos personales que guarda el sistema son el **nombre** y el **número de celular** del productor, más su
contraseña cifrada. El nombre es visible para los demás usuarios junto a los precios que reporta. La autorización
explícita de tratamiento de datos al crear la cuenta es la historia **HU-09**, todavía pendiente.
