BEGIN;
SET search_path TO streaming;
-- Vistas analíticas, no mecanismos de autorización por usuario.
CREATE VIEW v_actividad_diaria AS
SELECT i.fecha, count(*) AS interacciones, count(DISTINCT i.usuario_id) AS usuarios_activos,
 count(r.interaccion_id) FILTER (WHERE r.completa) AS reproducciones_completas,
 count(d.interaccion_id) AS descargas
FROM interaccion i LEFT JOIN registro r ON r.interaccion_id=i.id LEFT JOIN descarga d ON d.interaccion_id=i.id
GROUP BY i.fecha;
CREATE VIEW v_canciones AS
SELECT c.id,c.titulo,c.duracion,count(i.id) AS interacciones,
 count(r.interaccion_id) FILTER (WHERE r.completa) AS reproducciones_completas,
 count(d.interaccion_id) AS descargas
FROM cancion c LEFT JOIN interaccion i ON i.cancion_id=c.id
LEFT JOIN registro r ON r.interaccion_id=i.id LEFT JOIN descarga d ON d.interaccion_id=i.id GROUP BY c.id;
CREATE VIEW v_artistas AS
SELECT a.usuario_id,u.alias, count(DISTINCT cr.cancion_id) AS canciones,
 count(DISTINCT i.id) FILTER(WHERE r.completa) AS reproducciones_completas
FROM artista a JOIN usuario u ON u.id=a.usuario_id LEFT JOIN crear cr ON cr.artista_id=a.usuario_id
LEFT JOIN interaccion i ON i.cancion_id=cr.cancion_id LEFT JOIN registro r ON r.interaccion_id=i.id GROUP BY a.usuario_id,u.alias;
COMMIT;
