BEGIN;
SET search_path TO streaming;
-- Totales derivados: mantenerlos ante inserción, actualización y eliminación.
-- La duración de las canciones también se propaga a los lanzamientos.
CREATE FUNCTION streaming.actualizar_lanzamiento() RETURNS trigger LANGUAGE plpgsql SET search_path=streaming,pg_temp AS $$
DECLARE padre bigint; minutos numeric;
BEGIN
 IF TG_OP IN ('DELETE','UPDATE') THEN
  padre := (to_jsonb(OLD)->>TG_ARGV[0])::bigint;
  SELECT duracion INTO STRICT minutos FROM cancion WHERE id=OLD.cancion_id;
  UPDATE lanzamiento SET cantidad_de_canciones=cantidad_de_canciones-1, duracion_total=duracion_total-minutos WHERE id=padre;
 END IF;
 IF TG_OP IN ('INSERT','UPDATE') THEN
  padre := (to_jsonb(NEW)->>TG_ARGV[0])::bigint;
  SELECT duracion INTO STRICT minutos FROM cancion WHERE id=NEW.cancion_id;
  UPDATE lanzamiento SET cantidad_de_canciones=cantidad_de_canciones+1, duracion_total=duracion_total+minutos WHERE id=padre;
 END IF;
 RETURN NULL;
END $$;
CREATE TRIGGER lanzamiento_album AFTER INSERT OR UPDATE OR DELETE ON contiene_a FOR EACH ROW EXECUTE FUNCTION actualizar_lanzamiento('album_id');
CREATE TRIGGER lanzamiento_sencillo AFTER INSERT OR UPDATE OR DELETE ON contiene_s FOR EACH ROW EXECUTE FUNCTION actualizar_lanzamiento('sencillo_id');
CREATE TRIGGER lanzamiento_recopilacion AFTER INSERT OR UPDATE OR DELETE ON contiene_r FOR EACH ROW EXECUTE FUNCTION actualizar_lanzamiento('recopilacion_id');
CREATE FUNCTION streaming.actualizar_playlist() RETURNS trigger LANGUAGE plpgsql SET search_path=streaming,pg_temp AS $$
BEGIN
 IF TG_OP IN ('DELETE','UPDATE') THEN
  UPDATE playlist SET num_canciones=num_canciones-1 WHERE id=OLD.playlist_id;
 END IF;
 IF TG_OP IN ('INSERT','UPDATE') THEN
  UPDATE playlist SET num_canciones=num_canciones+1 WHERE id=NEW.playlist_id;
 END IF;
 RETURN NULL;
END $$;
CREATE TRIGGER playlist_total AFTER INSERT OR UPDATE OR DELETE ON contiene_p FOR EACH ROW EXECUTE FUNCTION actualizar_playlist();
CREATE FUNCTION streaming.propagar_duracion() RETURNS trigger LANGUAGE plpgsql SET search_path=streaming,pg_temp AS $$
BEGIN
 UPDATE lanzamiento l SET duracion_total=l.duracion_total + (NEW.duracion-OLD.duracion)*x.n
 FROM (SELECT lanzamiento_id, count(*) AS n FROM (
  SELECT album_id AS lanzamiento_id FROM contiene_a WHERE cancion_id=NEW.id
  UNION ALL SELECT sencillo_id FROM contiene_s WHERE cancion_id=NEW.id
  UNION ALL SELECT recopilacion_id FROM contiene_r WHERE cancion_id=NEW.id
 ) v GROUP BY lanzamiento_id) x WHERE l.id=x.lanzamiento_id;
 RETURN NULL;
END $$;
CREATE TRIGGER cambio_duracion AFTER UPDATE OF duracion ON cancion FOR EACH ROW WHEN (OLD.duracion IS DISTINCT FROM NEW.duracion) EXECUTE FUNCTION streaming.propagar_duracion();
COMMIT;
