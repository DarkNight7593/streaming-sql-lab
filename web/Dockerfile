FROM python:3.12-slim
WORKDIR /app
COPY web/requirements.txt /app/requirements.txt
RUN pip install --no-cache-dir -r requirements.txt && useradd --create-home demo
COPY web/app.py web/schema_catalog.py /app/
COPY web/static /app/static
COPY sql/ /app/sql/
COPY benchmark/query_1.sql benchmark/query_2.sql /app/benchmark/
USER demo
ENV PROJECT_ROOT=/app PYTHONUNBUFFERED=1
EXPOSE 8000
CMD ["uvicorn", "app:app", "--host", "0.0.0.0", "--port", "8000"]
