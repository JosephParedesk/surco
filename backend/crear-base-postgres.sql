-- Crea la base de datos y el usuario de la API. Se corre una sola vez, como superusuario:
--
--     psql -U postgres -f backend/crear-base-postgres.sql
--
-- En Windows psql.exe no queda en el PATH: está en C:\Program Files\PostgreSQL\<versión>\bin.
--
-- PostgreSQL no crea la base al conectarse, como sí hacía MySQL con createDatabaseIfNotExist.
-- Las tablas y el catálogo no se crean aquí: los crea Flyway al arrancar la API.

CREATE ROLE surco_app LOGIN;

CREATE DATABASE surco
    OWNER surco_app
    ENCODING 'UTF8';

-- El esquema public es del dueño de la base, para que Flyway pueda crear las tablas.
\connect surco
ALTER SCHEMA public OWNER TO surco_app;
GRANT ALL ON SCHEMA public TO surco_app;

-- \password pide la clave dos veces y no la muestra en pantalla, así que no queda en el
-- historial de la consola ni en este archivo. La misma clave va en la variable de entorno
-- SPRING_DATASOURCE_PASSWORD.
\password surco_app
