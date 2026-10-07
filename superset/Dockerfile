# Lab BI image: Apache Superset + ClickHouse SQLAlchemy driver.
# Classroom: Portfolio /learn/engineering/data-and-databases
FROM apache/superset:4.1.1

USER root
RUN pip install --no-cache-dir \
  "clickhouse-connect>=0.8.0,<0.9" \
  "psycopg2-binary>=2.9.9,<3"
USER superset

COPY --chown=superset:superset superset_config.py /app/pythonpath/superset_config.py
COPY --chown=superset:superset docker-init.sh /app/docker-init.sh
RUN chmod +x /app/docker-init.sh
