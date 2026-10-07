# Lab Airflow image: stock Airflow + dbt-clickhouse so DAGs can refresh marts.
# Build from compose/: docker compose build airflow-webserver
FROM apache/airflow:2.9.3-python3.12

USER airflow
RUN pip install --no-cache-dir "dbt-clickhouse>=1.8,<1.10"
