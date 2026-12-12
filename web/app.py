"""Local, read-only SQL explorer. Only versioned query IDs are accepted."""
import os
import re
import time
from pathlib import Path
from typing import Literal
from fastapi import FastAPI, HTTPException
from fastapi.staticfiles import StaticFiles
from fastapi.encoders import jsonable_encoder
from pydantic import BaseModel, ConfigDict
try:
    from .schema_catalog import build_catalog
except ImportError:
    from schema_catalog import build_catalog

ROOT = Path(os.environ.get("PROJECT_ROOT", Path(__file__).resolve().parents[1]))
LIMIT = 200
META = [
    ("top-canciones", "Top 10 canciones", "Reproducciones completas por canción.", "Vista · ORDER BY"),
    ("generos", "Géneros más escuchados", "Cruce de reproducciones, canciones y álbumes.", "JOIN · GROUP BY"),
    ("actividad", "Actividad diaria", "Interacciones, usuarios activos y descargas por fecha.", "Vista · agregación"),
    ("seguidores", "Seguidores por artista", "Ranking de artistas según seguidores.", "LEFT JOIN · COUNT"),
    ("ranking", "Ranking mensual", "Cinco canciones por mes, ordenadas por reproducciones.", "CTE · ROW_NUMBER"),
    ("calidad", "Control de calidad", "Interacciones con subtipos ausentes o duplicados. Cero filas es el resultado esperado en la demo.", "LEFT JOIN · validación"),
    ("benchmark-1", "Benchmark 1: álbumes rock", "Interacciones por género, duración y año de nacimiento.", "JOIN · HAVING"),
    ("benchmark-2", "Benchmark 2: descargas MP3", "Canciones con mayores y menores descargas según los filtros del informe.", "CTE · UNION ALL"),
]

def load_queries():
    source = (ROOT / "sql/06_reports.sql").read_text(encoding="utf-8")
    parts = re.split(r"^-- [1-6]\. .*\n", source, flags=re.M)
    if len(parts) != 7:
        raise RuntimeError("Unexpected report structure")
    statements = parts[1:] + [(ROOT / f"benchmark/query_{n}.sql").read_text(encoding="utf-8") for n in (1, 2)]
    queries = {}
    for (key, title, description, tag), raw in zip(META, statements, strict=True):
        sql = "\n".join(line for line in raw.splitlines() if not line.lstrip().startswith("--")).strip().removesuffix(";")
        if ";" in sql or not re.match(r"^(SELECT|WITH)\b", sql, re.I):
            raise RuntimeError(f"Invalid catalog query: {key}")
        queries[key] = dict(id=key, title=title, description=description, tag=tag, sql=sql)
    return queries

QUERIES = load_queries()
SCHEMA = build_catalog(ROOT)
app = FastAPI(title="Streaming SQL Lab", version="1.1.0")

class Execution(BaseModel):
    model_config = ConfigDict(extra="forbid")
    mode: Literal["run", "explain"] = "run"


def connect():
    import psycopg
    return psycopg.connect(host=os.getenv("PGHOST", "127.0.0.1"), port=os.getenv("PGPORT", "5433"), dbname=os.getenv("PGDATABASE", "streaming_demo"), user=os.getenv("PGUSER", "streaming_demo"), password=os.getenv("PGPASSWORD"), connect_timeout=4)


def execute(statement, mode):
    import psycopg
    try:
        conn = connect()
    except psycopg.Error as exc:
        raise HTTPException(503, "No se pudo conectar con PostgreSQL. Verifica Docker y la inicialización de datos.") from exc
    try:
        with conn:
            with conn.cursor() as cur:
                cur.execute("SET TRANSACTION READ ONLY")
                cur.execute("SET LOCAL statement_timeout = '15s'")
                cur.execute("SET LOCAL search_path TO streaming, pg_catalog")
                started = time.perf_counter()
                cur.execute(("EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT) " if mode == "explain" else "") + statement)
                columns = [column.name for column in cur.description]
                rows = cur.fetchmany(LIMIT + 1)
                elapsed = round((time.perf_counter() - started) * 1000, 2)
        return jsonable_encoder(dict(columns=columns, rows=rows[:LIMIT], truncated=len(rows)>LIMIT, elapsed_ms=elapsed, limit=LIMIT), custom_encoder={})
    except psycopg.Error as exc:
        if exc.sqlstate == "57014":
            raise HTTPException(408, "La consulta superó el límite de 15 segundos.") from exc
        raise HTTPException(500, "PostgreSQL no pudo ejecutar la consulta. Comprueba que el esquema streaming esté inicializado.") from exc


@app.get("/api/health")
def health():
    data = execute("SELECT (SELECT count(*) FROM usuario) AS usuarios, (SELECT count(*) FROM cancion) AS canciones, (SELECT count(*) FROM interaccion) AS interacciones", "run")
    return dict(status="connected", metrics=dict(zip(data["columns"], data["rows"][0])))

@app.get("/api/queries")
def catalog():
    return list(QUERIES.values())

@app.post("/api/queries/{query_id}/run")
def run(query_id: str, request: Execution):
    if query_id not in QUERIES:
        raise HTTPException(404, "Consulta no registrada.")
    return execute(QUERIES[query_id]["sql"], request.mode)

@app.get("/api/schema")
def schema_catalog():
    return SCHEMA

@app.get("/api/schema/{kind}/{name}/preview")
def schema_preview(kind: Literal["tables", "views"], name: str):
    if name not in {obj["name"] for obj in SCHEMA[kind]}:
        raise HTTPException(404, "Objeto no registrado.")
    # All identifiers originate from the trusted catalog, never arbitrary input.
    return execute(f'SELECT * FROM streaming."{name}" LIMIT 20', "run")

app.mount("/", StaticFiles(directory=Path(__file__).parent / "static", html=True), name="frontend")
