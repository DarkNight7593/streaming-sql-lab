# Modelo relacional

En el modelo de 2024, un artista publica lanzamientos y puede colaborar con otros artistas en una canción. Un usuario crea listas e interactúa con las canciones mediante reproducciones, descargas o reseñas. El equipo tradujo estas relaciones a 19 tablas con claves primarias y foráneas. [Diagrama académico, p. 12](informe-academico-2024.pdf#page=12) · [Modelo relacional, p. 16](informe-academico-2024.pdf#page=16)

La reconstrucción mantiene las 19 tablas. Usa nombres en `snake_case`, identificadores enteros, duraciones en minutos y tamaños en MB. En los perfiles de demostración, el alias y el correo son únicos y los datos son ficticios. [Esquema actual](../sql/01_schema.sql) · [Diagrama con las claves](../web/static/schema.svg)

```mermaid
erDiagram
    USUARIO ||--o| ARTISTA : es
    USUARIO ||--o| CLIENTE : es
    ARTISTA ||--o{ SEGUIR : seguido
    CLIENTE ||--o{ SEGUIR : sigue
    ARTISTA ||--o{ LANZAMIENTO : publica
    LANZAMIENTO ||--o| SENCILLO : clasifica
    LANZAMIENTO ||--o| ALBUM : clasifica
    LANZAMIENTO ||--o| RECOPILACION : clasifica
    CANCION ||--o| CONTIENE_S : participa
    SENCILLO ||--o{ CONTIENE_S : incluye
    CANCION ||--o| CONTIENE_A : participa
    ALBUM ||--o{ CONTIENE_A : incluye
    CANCION ||--o{ CONTIENE_R : participa
    RECOPILACION ||--o{ CONTIENE_R : incluye
    CANCION ||--o{ CREAR : autoria
    ARTISTA ||--o{ CREAR : autoria
    USUARIO ||--o{ PLAYLIST : crea
    PLAYLIST ||--o{ CONTIENE_P : contiene
    CANCION ||--o{ CONTIENE_P : aparece
    USUARIO ||--o{ INTERACCION : realiza
    CANCION ||--o{ INTERACCION : recibe
    INTERACCION ||--o| RESENA : califica
    INTERACCION ||--o| REGISTRO : reproduce
    INTERACCION ||--o| DESCARGA : descarga
```

| Tabla | Función | Clave primaria |
|---|---|---|
| usuario | Perfil de usuario sintético | id |
| artista | Especialización artista | usuario_id |
| cliente | Especialización cliente | usuario_id |
| seguir | Seguimiento cliente-artista | artista_id, cliente_id |
| lanzamiento | Publicación y totales derivados | id |
| sencillo | Datos de sencillo | lanzamiento_id |
| album | Género del álbum | lanzamiento_id |
| recopilacion | Temática | lanzamiento_id |
| cancion | Título y duración | id |
| playlist | Colección de usuario | id |
| contiene_p | Canciones de playlist | playlist_id, cancion_id |
| interaccion | Evento de usuario y canción | id |
| resena | Comentario y puntuación | interaccion_id |
| registro | Reproducción | interaccion_id |
| descarga | Descarga de archivo | interaccion_id |
| crear | Autoría musical | cancion_id, artista_id |
| contiene_s | Canción de sencillo | cancion_id |
| contiene_a | Canción de álbum | cancion_id |
| contiene_r | Canción de recopilación | cancion_id, recopilacion_id |

El diagrama muestra las cardinalidades del SQL actual. El informe también propone hasta dos canciones por sencillo y un único subtipo por lanzamiento. Estas reglas se cumplen en la carga de demostración y el DDL permite otros casos. [Reglas del modelo, pp. 17–18](informe-academico-2024.pdf#page=17)

## Totales y vistas

En 2024, los triggers actualizaban la cantidad de canciones y la duración del lanzamiento cuando se añadía una canción. También mantenían el número de canciones de cada lista. En la demo responden además a cambios y eliminaciones, y propagan las correcciones de duración. [Triggers del informe, pp. 60–62](informe-academico-2024.pdf#page=60) · [Implementación actual](../sql/02_triggers.sql)

Las vistas académicas ofrecían datos de perfil, favoritos e historial del usuario e información para el artista. Las tres vistas de la demo resumen actividad diaria, canciones y artistas para alimentar los reportes. [Vistas del informe, pp. 62–63](informe-academico-2024.pdf#page=62) · [Vistas de la demo](../sql/03_views.sql) · [Seis reportes](../sql/06_reports.sql)
