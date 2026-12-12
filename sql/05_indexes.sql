-- Índices secundarios inspirados en los experimentos de 2024.
SET search_path TO streaming;
CREATE INDEX IF NOT EXISTS idx_album_genero ON album USING hash(genero);
CREATE INDEX IF NOT EXISTS idx_cancion_duracion ON cancion(duracion);
CREATE INDEX IF NOT EXISTS idx_usuario_nacimiento ON usuario(fecha_nacimiento);
CREATE INDEX IF NOT EXISTS idx_crear_fecha ON crear(fecha);
CREATE INDEX IF NOT EXISTS idx_descarga_tamano ON descarga(tamano);
-- Índices adicionales de portafolio para joins y filtros habituales.
CREATE INDEX IF NOT EXISTS idx_interaccion_cancion ON interaccion(cancion_id);
CREATE INDEX IF NOT EXISTS idx_interaccion_usuario ON interaccion(usuario_id);
CREATE INDEX IF NOT EXISTS idx_interaccion_fecha ON interaccion(fecha);
CREATE INDEX IF NOT EXISTS idx_contiene_a_album ON contiene_a(album_id);
ANALYZE;
