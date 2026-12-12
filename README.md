# Streaming SQL Lab · Diseño y rendimiento en PostgreSQL

En el curso de Base de Datos de UTEC diseñamos una base de 19 tablas para relacionar el catálogo de una plataforma musical con las reproducciones, reseñas y descargas de sus usuarios. Estudiamos cómo cambia el rendimiento de las consultas al indexar los datos y aumentar su volumen.

Trabajo conjunto de **José Ignacio Aguilar Millones** y **Juan Rodolfo Inca Acuña**, julio de 2024.

[Informe original (PDF)](docs/informe-academico-2024.pdf) · [Diagrama y modelo de datos](docs/data-model.md) · [Consultas y resultados del benchmark](benchmark/README.md)

## Modelo relacional y método

Una lista puede contener muchas canciones y una canción puede aparecer en varias listas. Una tabla intermedia representa esa relación. Su clave primaria combina lista y canción para evitar duplicados, y un trigger actualiza el total de canciones al añadir una. [Esquema SQL](sql/01_schema.sql) · [Triggers en PL/pgSQL](sql/02_triggers.sql)

Probamos dos consultas en cuatro escalas, de 1 000 a 1 000 000 de registros. Usamos un índice hash para buscar coincidencias exactas de género e índices B-tree para filtrar por rangos de fecha, duración y tamaño. Con `EXPLAIN ANALYZE` observamos qué índices eligió PostgreSQL y cuánto tardó cada consulta. [Método, pp. 30–31](docs/informe-academico-2024.pdf#page=30) · [Índices de la demo](sql/05_indexes.sql)

## Resultados del informe de 2024

Medición histórica a escala de **100 000 registros**. Cada tiempo es el promedio publicado de diez ejecuciones. [Sin índices del experimento, p. 56](docs/informe-academico-2024.pdf#page=56) · [Con índices, p. 57](docs/informe-academico-2024.pdf#page=57)

| Pregunta | Sin índices del experimento | Con índices | SQL de la demo |
| --- | ---: | ---: | --- |
| ¿Qué álbumes de rock superaron diez interacciones de personas nacidas en 1990, contando solo canciones de 4 a 8 minutos? | 1 111,29 ms | 209,13 ms | [Consulta 1](benchmark/query_1.sql) |
| Entre las canciones creadas en 2023 con descargas MP3 de 5 a 20 MB, ¿cuáles fueron las cinco más descargadas y las cinco menos descargadas? | 1 371,52 ms | 694,04 ms | [Consulta 2](benchmark/query_2.sql) |

**Conclusión.** El volumen influye en el coste que PostgreSQL estima para cada plan. En la consulta de rock, a escala de 100 000 eligió los índices de género y fecha de nacimiento. Con un millón eligió género y duración. Los tiempos reflejan el efecto conjunto de los índices y los ajustes del planificador. [Discusión, p. 59](docs/informe-academico-2024.pdf#page=59)

## Probar la demo

La demo actual reconstruye el modelo en PostgreSQL 16 con datos sintéticos. Desde el navegador puedes ejecutar las dos consultas del informe y seis reportes mediante FastAPI. [SQL de los reportes](sql/06_reports.sql)

Con Docker en marcha y Compose v2 o posterior, abre una terminal en la carpeta de `compose.yaml`. Los comandos funcionan en PowerShell, macOS y Linux.

```sh
cp .env.example .env
docker compose up -d --build --wait
```

Abre [la demo local](http://localhost:8000), selecciona **Benchmark 1: álbumes rock** y pulsa **Ejecutar consulta**. Verás el total de interacciones por álbum. Pulsa **EXPLAIN ANALYZE** para leer el plan de tu ejecución.

Si los puertos 8000 o 5433 están ocupados, ajusta `WEB_PORT` o `DB_PORT` en `.env` antes del segundo comando. Para detener la demo y conservar los datos, usa `docker compose down`.

![Consulta de las diez canciones más reproducidas en la demo local](docs/web-preview.png)
