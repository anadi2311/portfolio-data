"""Hourly dbt refresh for the Learn analytics specimen.

Does NOT start Neon, Debezium, Redpanda, or ClickHouse — those stay always-on in Compose.
This DAG only: ClickHouse ping → Connect connector RUNNING → dbt run → dbt test.

Paused on creation so idle Docker does not keep firing. Unpause in the Airflow UI
when you want the hourly schedule (or use Trigger for a one-shot run).

ClickHouse host inside the lab network is the Compose service name `clickhouse`
(not localhost). CLICKHOUSE_* come from the airflow container environment.
"""

from __future__ import annotations

from datetime import datetime

from airflow import DAG
from airflow.operators.bash import BashOperator

CLICKHOUSE_PING = "curl -sf http://clickhouse:8123/ping | grep -q Ok"

CONNECT_STATUS = (
    "curl -sf http://connect:8083/connectors/portfolio-neon/status "
    "| grep -q '\"state\":\"RUNNING\"'"
)

DBT = (
    "cd /opt/airflow/dbt && "
    "test -f profiles.yml || cp profiles.yml.example profiles.yml && "
    "dbt {cmd} --project-dir /opt/airflow/dbt --profiles-dir /opt/airflow/dbt"
)

with DAG(
    dag_id="portfolio_dbt_hourly",
    description="CDC healthy enough → dbt run → dbt test (lab ClickHouse)",
    start_date=datetime(2026, 1, 1),
    schedule="0 * * * *",  # top of every hour
    catchup=False,
    max_active_runs=1,
    is_paused_upon_creation=True,
    tags=["portfolio-data", "dbt", "lab"],
) as dag:
    ping_clickhouse = BashOperator(
        task_id="ping_clickhouse",
        bash_command=CLICKHOUSE_PING,
    )

    check_debezium_connector = BashOperator(
        task_id="check_debezium_connector",
        bash_command=CONNECT_STATUS,
    )

    dbt_run = BashOperator(
        task_id="dbt_run",
        bash_command=DBT.format(cmd="run"),
    )

    dbt_test = BashOperator(
        task_id="dbt_test",
        bash_command=DBT.format(cmd="test"),
    )

    ping_clickhouse >> check_debezium_connector >> dbt_run >> dbt_test
