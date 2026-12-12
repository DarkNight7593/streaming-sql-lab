-- Reconstrucción de portafolio basada en el modelo académico de 2024.
-- Ejecutar únicamente en una base de datos de demostración nueva.
BEGIN;
CREATE SCHEMA streaming;
SET search_path TO streaming;
CREATE TABLE usuario (
 id bigint PRIMARY KEY, nombre text NOT NULL, apellido text NOT NULL,
 alias text NOT NULL UNIQUE, correo text NOT NULL UNIQUE, pais text NOT NULL,
 fecha_nacimiento date NOT NULL, fecha_registro date NOT NULL, descripcion text NOT NULL DEFAULT ''
);
CREATE TABLE artista (usuario_id bigint PRIMARY KEY REFERENCES usuario(id), anio_debut integer NOT NULL);
CREATE TABLE cliente (usuario_id bigint PRIMARY KEY REFERENCES usuario(id), tipo_suscripcion text NOT NULL CHECK (tipo_suscripcion IN ('free','premium')));
CREATE TABLE seguir (artista_id bigint REFERENCES artista(usuario_id), cliente_id bigint REFERENCES cliente(usuario_id), fecha date NOT NULL, PRIMARY KEY(artista_id,cliente_id));
CREATE TABLE lanzamiento (id bigint PRIMARY KEY, artista_id bigint NOT NULL REFERENCES artista(usuario_id), titulo text NOT NULL, fecha_creacion date NOT NULL, discografica text NOT NULL DEFAULT '', cantidad_de_canciones integer NOT NULL DEFAULT 0 CHECK(cantidad_de_canciones>=0), duracion_total numeric(16,2) NOT NULL DEFAULT 0 CHECK(duracion_total>=0));
CREATE TABLE sencillo (lanzamiento_id bigint PRIMARY KEY REFERENCES lanzamiento(id), puesto integer CHECK(puesto>0), premio boolean NOT NULL DEFAULT false);
CREATE TABLE album (lanzamiento_id bigint PRIMARY KEY REFERENCES lanzamiento(id), genero text NOT NULL);
CREATE TABLE recopilacion (lanzamiento_id bigint PRIMARY KEY REFERENCES lanzamiento(id), tematica text NOT NULL);
CREATE TABLE cancion (id bigint PRIMARY KEY, titulo text NOT NULL, duracion numeric(8,2) NOT NULL CHECK(duracion>0));
CREATE TABLE playlist (id bigint PRIMARY KEY, usuario_id bigint NOT NULL REFERENCES usuario(id), titulo text NOT NULL, estado text NOT NULL CHECK(estado IN ('publica','privada')), fecha_creacion date NOT NULL, num_canciones integer NOT NULL DEFAULT 0 CHECK(num_canciones>=0));
CREATE TABLE contiene_p (playlist_id bigint REFERENCES playlist(id), cancion_id bigint REFERENCES cancion(id), PRIMARY KEY(playlist_id,cancion_id));
CREATE TABLE interaccion (id bigint PRIMARY KEY, cancion_id bigint NOT NULL REFERENCES cancion(id), usuario_id bigint NOT NULL REFERENCES usuario(id), fecha date NOT NULL);
CREATE TABLE resena (interaccion_id bigint PRIMARY KEY REFERENCES interaccion(id), comentario text NOT NULL, puntaje integer NOT NULL CHECK(puntaje BETWEEN 1 AND 5));
CREATE TABLE registro (interaccion_id bigint PRIMARY KEY REFERENCES interaccion(id), completa boolean NOT NULL, duracion numeric(8,2) NOT NULL CHECK(duracion>=0), dispositivo text NOT NULL);
CREATE TABLE descarga (interaccion_id bigint PRIMARY KEY REFERENCES interaccion(id), calidad text NOT NULL, tamano numeric(8,2) NOT NULL CHECK(tamano>0), formato text NOT NULL);
CREATE TABLE crear (cancion_id bigint REFERENCES cancion(id), artista_id bigint REFERENCES artista(usuario_id), rol text NOT NULL, ubicacion text NOT NULL, fecha date NOT NULL, PRIMARY KEY(cancion_id,artista_id));
CREATE TABLE contiene_s (cancion_id bigint PRIMARY KEY REFERENCES cancion(id), sencillo_id bigint NOT NULL REFERENCES sencillo(lanzamiento_id));
CREATE TABLE contiene_a (cancion_id bigint PRIMARY KEY REFERENCES cancion(id), album_id bigint NOT NULL REFERENCES album(lanzamiento_id));
CREATE TABLE contiene_r (cancion_id bigint REFERENCES cancion(id), recopilacion_id bigint REFERENCES recopilacion(lanzamiento_id), PRIMARY KEY(cancion_id,recopilacion_id));
COMMIT;
