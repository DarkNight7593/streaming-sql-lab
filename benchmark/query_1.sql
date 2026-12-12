-- Adaptación de la consulta 1 del informe, pág. 29–30.
SELECT a.lanzamiento_id,count(i.id) AS interacciones
FROM streaming.album a JOIN streaming.contiene_a ca ON ca.album_id=a.lanzamiento_id
JOIN streaming.cancion c ON c.id=ca.cancion_id
JOIN streaming.interaccion i ON i.cancion_id=c.id
JOIN streaming.usuario u ON u.id=i.usuario_id
WHERE a.genero='Rock' AND c.duracion BETWEEN 4 AND 8
AND u.fecha_nacimiento>=DATE '1990-01-01' AND u.fecha_nacimiento<DATE '1991-01-01'
GROUP BY a.lanzamiento_id HAVING count(i.id)>10;
