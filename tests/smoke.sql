\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path TO streaming;
DO $$
DECLARE n bigint; p bigint; c bigint; a bigint; v numeric; orig numeric; k integer;
BEGIN
 SELECT count(*) INTO n FROM information_schema.tables WHERE table_schema='streaming' AND table_type='BASE TABLE';
 IF n<>19 THEN RAISE EXCEPTION 'Expected 19 tables, got %',n; END IF;
 IF (SELECT count(*) FROM usuario)<1000 THEN RAISE EXCEPTION 'Seed missing'; END IF;
 IF EXISTS (SELECT 1 FROM playlist pl LEFT JOIN (SELECT playlist_id,count(*) AS n FROM contiene_p GROUP BY playlist_id) cp ON cp.playlist_id=pl.id WHERE pl.num_canciones<>coalesce(cp.n,0)) THEN RAISE EXCEPTION 'Playlist totals differ'; END IF;
 IF EXISTS (SELECT 1 FROM lanzamiento l LEFT JOIN (SELECT lid,count(*) n,sum(c.duracion) d FROM (SELECT album_id lid,cancion_id FROM contiene_a UNION ALL SELECT sencillo_id,cancion_id FROM contiene_s UNION ALL SELECT recopilacion_id,cancion_id FROM contiene_r) x JOIN cancion c ON c.id=x.cancion_id GROUP BY lid) t ON t.lid=l.id WHERE l.cantidad_de_canciones<>coalesce(t.n,0) OR l.duracion_total<>coalesce(t.d,0)) THEN RAISE EXCEPTION 'Launch totals differ'; END IF;
 IF (SELECT sum(interacciones) FROM v_actividad_diaria)<>(SELECT count(*) FROM interaccion) THEN RAISE EXCEPTION 'Report count mismatch'; END IF;
 SELECT playlist_id,cancion_id INTO p,c FROM contiene_p LIMIT 1;
 SELECT num_canciones INTO k FROM playlist WHERE id=p;
 DELETE FROM contiene_p WHERE playlist_id=p AND cancion_id=c;
 IF (SELECT num_canciones FROM playlist WHERE id=p)<>k-1 THEN RAISE EXCEPTION 'Delete trigger failed'; END IF;
 INSERT INTO contiene_p VALUES(p,c);
 IF (SELECT num_canciones FROM playlist WHERE id=p)<>k THEN RAISE EXCEPTION 'Insert trigger failed'; END IF;
 SELECT ca.album_id,ca.cancion_id,l.duracion_total INTO a,c,orig FROM contiene_a ca JOIN lanzamiento l ON l.id=ca.album_id LIMIT 1;
 UPDATE cancion SET duracion=duracion+1 WHERE id=c;
 SELECT duracion_total INTO v FROM lanzamiento WHERE id=a;
 IF v<>orig+1 THEN RAISE EXCEPTION 'Duration propagation failed'; END IF;
 BEGIN
  INSERT INTO usuario SELECT * FROM usuario WHERE id=1;
  RAISE EXCEPTION 'Duplicate allowed';
 EXCEPTION WHEN unique_violation THEN NULL; END;
 BEGIN
  INSERT INTO descarga VALUES(-1,'alta',5,'MP3');
  RAISE EXCEPTION 'Invalid FK allowed';
 EXCEPTION WHEN foreign_key_violation THEN NULL; END;
 RAISE NOTICE 'Smoke checks passed';
END $$;
ROLLBACK;
