-- HU-09: autorización de tratamiento de datos personales (Ley 1581 de 2012).
--
-- El sistema guarda el nombre y el celular del productor, que son datos personales, y el nombre
-- queda visible junto a los precios que reporta. La ley exige autorización previa, expresa e
-- informada, y exige poder demostrarla: por eso no basta con mostrar el aviso, hay que dejar
-- constancia de quién autorizó, cuándo y qué versión de la política aceptó.

ALTER TABLE usuario ADD COLUMN autorizacion_datos BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE usuario ADD COLUMN fecha_autorizacion TIMESTAMP(6);
ALTER TABLE usuario ADD COLUMN politica_version VARCHAR(20);

-- Las cuentas que ya existen son de pruebas y de la carga de datos de demostración: son anteriores
-- a la historia y se quedan sin autorización, que es la verdad. Las cuentas del piloto nacen todas
-- con autorización porque el servidor no deja crear una sin ella.
