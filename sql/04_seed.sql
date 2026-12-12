-- psql -v n=10000 -f sql/04_seed.sql. Una sola carga sobre esquema vacío.
\if :{?n}
\else
\set n 10000
\endif
BEGIN;
SET search_path TO streaming;
CREATE TEMP TABLE seed_config(n integer CHECK(n BETWEEN 1000 AND 1000000), a integer) ON COMMIT DROP;
INSERT INTO seed_config VALUES (:'n'::integer, :'n'::integer/10);
INSERT INTO usuario SELECT g,'Nombre '||g,'Apellido '||g,'usuario_'||g,'usuario_'||g||'@example.invalid', (ARRAY['Perú','Chile','Colombia'])[1+g%3], CASE WHEN g%4=0 THEN date '1990-01-01'+g%365 ELSE date '1975-01-01'+(g::bigint*7919%18000)::integer END, date '2024-01-01'+g%365,'' FROM seed_config,generate_series(1,n) g;
INSERT INTO artista SELECT g,2000+g%24 FROM seed_config,generate_series(1,a) g;
INSERT INTO cliente SELECT g,CASE WHEN g%3=0 THEN 'premium' ELSE 'free' END FROM seed_config,generate_series(a+1,n) g;
INSERT INTO seguir SELECT 1+g%a,g,date '2024-01-01'+g%365 FROM seed_config,generate_series(a+1,n) g;
INSERT INTO lanzamiento(id,artista_id,titulo,fecha_creacion) SELECT g,1+(g-1)%a,'Lanzamiento '||g,date '2023-01-01'+g%365 FROM seed_config,generate_series(1,3*a) g;
INSERT INTO album SELECT g,(ARRAY['Rock','Pop','Jazz','Electrónica'])[1+g%4] FROM seed_config,generate_series(1,a) g;
INSERT INTO sencillo(lanzamiento_id) SELECT g FROM seed_config,generate_series(a+1,2*a) g;
INSERT INTO recopilacion SELECT g,'Selección '||g FROM seed_config,generate_series(2*a+1,3*a) g;
INSERT INTO cancion SELECT g,'Canción '||g,4+(g%500)/100.0 FROM seed_config,generate_series(1,n) g;
INSERT INTO crear SELECT g,1+(g-1)%a,'Intérprete','Demo',date '2023-01-01'+g%730 FROM seed_config,generate_series(1,n) g;
INSERT INTO contiene_a SELECT g,1+(g-1)%a FROM seed_config,generate_series(1,n) g;
INSERT INTO contiene_s SELECT g,a+g FROM seed_config,generate_series(1,a) g;
INSERT INTO contiene_r SELECT g,2*a+1+(g-1)%a FROM seed_config,generate_series(1,n) g;
INSERT INTO playlist(id,usuario_id,titulo,estado,fecha_creacion) SELECT g,a+g,'Playlist '||g,CASE WHEN g%2=0 THEN 'publica' ELSE 'privada' END,date '2024-01-01'+g%365 FROM seed_config,generate_series(1,a) g;
INSERT INTO contiene_p SELECT 1+(g-1)%a,g FROM seed_config,generate_series(1,n) g;
-- Se distribuyen n interacciones entre aproximadamente n/100 canciones para obtener agregaciones útiles.
INSERT INTO interaccion SELECT g,1+((g::bigint*37+g/greatest(1,a/10))%greatest(1,a/10)),a+1+((g::bigint*97+g/7)%(n-a)),date '2024-01-01'+g%365 FROM seed_config,generate_series(1,n) g;
INSERT INTO registro SELECT id,id%5<>0,2+(id%300)/100.0,'web' FROM interaccion WHERE id%3=0;
INSERT INTO descarga SELECT id,'alta',5+(id%2000)/100.0,CASE WHEN id%2=0 THEN 'MP3' ELSE 'FLAC' END FROM interaccion WHERE id%3=1;
INSERT INTO resena SELECT id,'Reseña sintética',1+id%5 FROM interaccion WHERE id%3=2;
COMMIT;
ANALYZE streaming.usuario; ANALYZE streaming.album; ANALYZE streaming.cancion; ANALYZE streaming.interaccion; ANALYZE streaming.crear; ANALYZE streaming.descarga; ANALYZE streaming.contiene_a;
