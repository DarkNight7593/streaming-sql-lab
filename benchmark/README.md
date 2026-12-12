# Consultas y mediciones

## El experimento de 2024

El equipo ejecutó dos consultas en PostgreSQL 16.0 con las escalas de 1 000, 10 000, 100 000 y 1 000 000 de registros. Cada escala identifica un conjunto de datos simulados. El informe no detalla el número de filas por tabla. [Consultas y metodología, pp. 29–32](../docs/informe-academico-2024.pdf#page=29)

| Consulta | Qué contó el equipo | Qué devuelve la adaptación actual |
| --- | --- | --- |
| [1 · Álbumes de rock](query_1.sql) | Interacciones de personas nacidas en 1990 con canciones de 4 a 8 minutos. El umbral de más de 10 se aplica al total del álbum. | Identificador del álbum y número de interacciones. El original devolvía el identificador. |
| [2 · Descargas MP3](query_2.sql) | Las cinco canciones con más descargas y las cinco con menos entre las que tuvieron descargas MP3 de 5 a 20 MB y algún crédito de creación en 2023. El año corresponde a la creación. | Identificador, total y grupo (`top` o `bottom`). Desempata por identificador y conserva ambos grupos si una canción aparece en los dos. El original usaba `UNION`. |

En la primera condición el equipo desactivó cuatro opciones del planificador relacionadas con las uniones, los recorridos por mapa de bits y la ordenación. En la segunda las reactivó y creó índices específicos para cada consulta. Usó un índice hash para el género y B-tree para los filtros por duración, nacimiento, fecha de creación y tamaño de descarga. Registró diez ejecuciones por condición. [Metodología e índices, pp. 30–31](../docs/informe-academico-2024.pdf#page=30)

El [CSV histórico](historical_results.csv) transcribe en milisegundos las filas «Promedio» de las tablas 21–24. Al calcular la media de las diez iteraciones visibles, cuatro valores difieren del promedio impreso. El CSV conserva la cifra publicada en cada caso. [Tablas 21–22, p. 56](../docs/informe-academico-2024.pdf#page=56) · [Tablas 23–24, p. 57](../docs/informe-academico-2024.pdf#page=57)

| Consulta | Escala | Condición | Promedio impreso (ms) | Media de las iteraciones (ms) |
| --- | ---: | --- | ---: | ---: |
| 2 | 1 000 | Sin índices del experimento | 374,7744 | 371,0080 |
| 2 | 1 000 000 | Sin índices del experimento | 11 951,0978 | 11 901,1505 |
| 1 | 10 000 | Con índices | 23,6122 | 23,6420 |
| 2 | 1 000 | Con índices | 4,7017 | 4,3192 |

## Comparar planes en la demo actual

Desde la raíz del proyecto, con [la demo en marcha](../README.md), ejecuta el benchmark en la base local.

```sh
docker compose exec -T db psql -X -U streaming_demo -d streaming_demo -f /workspace/benchmark/run.sql
```

El [script](run.sql) ejecuta cada consulta una vez por condición con `EXPLAIN (ANALYZE, BUFFERS, SETTINGS)`. En una transacción retira los nueve índices secundarios de la demo, mide las consultas, recrea los índices y repite la medición. Mantiene los ajustes del planificador y los índices de las claves primarias y restricciones únicas. El `ROLLBACK` final restaura los índices iniciales. La operación puede bloquear otras consultas mientras se ejecuta.

La [carga actual](../sql/04_seed.sql) genera sus propios datos. `DEMO_ROWS` fija cuántas filas habrá en cada una de las tablas de usuarios, canciones e interacciones al inicializar un volumen nuevo. Los tiempos dependen de esa distribución, la caché y el equipo. Para comparar escalas, conviene alternar el orden de las condiciones y registrar la dispersión entre repeticiones.
