-- Adaptación de consulta 2. Ranking separado para conservar el contexto de ambos extremos.
WITH descargas AS (
 SELECT c.id,count(d.interaccion_id) AS total FROM streaming.cancion c
 JOIN streaming.interaccion i ON i.cancion_id=c.id JOIN streaming.descarga d ON d.interaccion_id=i.id
 WHERE d.formato='MP3' AND d.tamano BETWEEN 5 AND 20
 AND EXISTS (SELECT 1 FROM streaming.crear cr WHERE cr.cancion_id=c.id AND cr.fecha>=DATE '2023-01-01' AND cr.fecha<DATE '2024-01-01') GROUP BY c.id
), extremos AS (
 (SELECT 'top' AS grupo,id,total FROM descargas ORDER BY total DESC,id LIMIT 5)
 UNION ALL
 (SELECT 'bottom' AS grupo,id,total FROM descargas ORDER BY total,id LIMIT 5)
) SELECT * FROM extremos ORDER BY grupo,CASE WHEN grupo='top' THEN -total ELSE total END,id;
