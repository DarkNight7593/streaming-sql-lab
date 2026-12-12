SET search_path TO streaming;
-- 1. Top 10 canciones por reproducciones completas.
SELECT titulo,reproducciones_completas FROM v_canciones ORDER BY reproducciones_completas DESC,id LIMIT 10;
-- 2. Géneros más escuchados (solo álbum principal).
SELECT a.genero,count(*) AS reproducciones FROM registro r JOIN interaccion i ON i.id=r.interaccion_id JOIN contiene_a ca ON ca.cancion_id=i.cancion_id JOIN album a ON a.lanzamiento_id=ca.album_id WHERE r.completa GROUP BY a.genero ORDER BY reproducciones DESC,a.genero;
-- 3. Actividad diaria.
SELECT * FROM v_actividad_diaria ORDER BY fecha;
-- 4. Seguidores por artista.
SELECT u.alias,count(s.cliente_id) AS seguidores FROM artista a JOIN usuario u ON u.id=a.usuario_id LEFT JOIN seguir s ON s.artista_id=a.usuario_id GROUP BY u.alias ORDER BY seguidores DESC,u.alias LIMIT 10;
-- 5. Ranking mensual de canciones usando función de ventana.
WITH mensual AS (SELECT date_trunc('month',i.fecha)::date AS mes,i.cancion_id,count(*) AS reproducciones FROM interaccion i JOIN registro r ON r.interaccion_id=i.id WHERE r.completa GROUP BY 1,2), ranking AS (SELECT *,row_number() OVER(PARTITION BY mes ORDER BY reproducciones DESC,cancion_id) AS posicion FROM mensual) SELECT * FROM ranking WHERE posicion<=5 ORDER BY mes,posicion;
-- 6. Control de calidad: comprobar categorías ausentes o solapadas en los datos demo.
SELECT i.id FROM interaccion i LEFT JOIN registro r ON r.interaccion_id=i.id LEFT JOIN descarga d ON d.interaccion_id=i.id LEFT JOIN resena s ON s.interaccion_id=i.id WHERE num_nonnulls(r.interaccion_id,d.interaccion_id,s.interaccion_id)<>1;
