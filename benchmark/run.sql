\set ON_ERROR_STOP on
\timing on
-- Solo en una BD demo. El ROLLBACK restaura el estado original de los índices.
BEGIN;
SET LOCAL search_path TO streaming;
DROP INDEX IF EXISTS idx_album_genero,idx_cancion_duracion,idx_usuario_nacimiento,idx_crear_fecha,idx_descarga_tamano,idx_interaccion_cancion,idx_interaccion_usuario,idx_interaccion_fecha,idx_contiene_a_album;
\echo 'Baseline: PK y restricciones intactas, sin índices secundarios del proyecto'
\ir explain_1.sql
\ir explain_2.sql
\ir ../sql/05_indexes.sql
\echo 'Optimizado: mismos parámetros del planificador, con índices secundarios'
\ir explain_1.sql
\ir explain_2.sql
ROLLBACK;
