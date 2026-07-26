import os
from datetime import datetime

from cosmos import DbtDag, ProjectConfig, ProfileConfig, ExecutionConfig
from cosmos.profiles import SnowflakeEncryptedPrivateKeyFilePemProfileMapping

profile_config = ProfileConfig(
    profile_name="data_pipeline",
    target_name="dev",
    profile_mapping=SnowflakeEncryptedPrivateKeyFilePemProfileMapping(
        conn_id="snowflake_conn",
        profile_args={"database": "DBT_DB", "schema": "DBT_SCHEMA"},
    ),
)

profile_args={
    "database": "DBT_DB",
    "schema": "DBT_SCHEMA",
    "query_tag": "airflow_cosmos",
}

dbt_snowflake_dag = DbtDag(
    project_config=ProjectConfig("/usr/local/airflow/dags/dbt/data_pipeline"),
    operator_args={"install_deps": True},
    profile_config=profile_config,
    execution_config=ExecutionConfig(
        dbt_executable_path=f"{os.environ['AIRFLOW_HOME']}/dbt_venv/bin/dbt",
    ),
    schedule="@daily",
    start_date=datetime(2026, 1, 1),
    catchup=False,
    dag_id="dbt_dag",
)