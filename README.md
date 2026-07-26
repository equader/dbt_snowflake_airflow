# dbt + Snowflake + Airflow (Cosmos)

A dbt project that transforms TPCH order data in Snowflake, orchestrated by
Airflow using [astronomer-cosmos](https://astronomer.github.io/astronomer-cosmos/)
and run locally via the Astro CLI.

## Project structure

- `data_pipeline/` — the dbt project (models, tests, macros) as developed/run standalone.
- `dbt-dag/` — the Astro/Airflow project.
  - `dags/dbt_dag.py` — generates one Airflow DAG per dbt model using Cosmos.
  - `dags/dbt/data_pipeline/` — copy of the dbt project, used by the DAG inside the container.
  - `include/snowflake_key.p8` — Snowflake private key (not committed, see below).
- `snowflake_setup/setup.sql` — Snowflake-side setup: warehouse/database/role
  creation, grants, key-pair auth registration, and the ad-hoc queries used to
  verify the pipeline. Usernames and keys are placeholders — fill in your own.

## Data flow (dbt model dependencies)

```
stg_tpch_orders       (source: tpch.orders)
stg_tpch_line_items   (source: tpch.lineitem)
        |
        v
int_order_items
        |
        v
int_order_items_summary
        |
        v
fct_orders
```

Cosmos reads this graph directly from the dbt project's `ref()`/`source()`
calls and builds matching Airflow task dependencies automatically — task
order is not written by hand in `dbt_dag.py`.

## Setup steps taken

1. **Snowflake setup** (`snowflake_setup/setup.sql`) — as `ACCOUNTADMIN`,
   created the `dbt_wh` warehouse, `dbt_db` database, and `dbt_role`, granted
   the role to the user, and granted access to `SNOWFLAKE_SAMPLE_DATA`
   (TPCH) for the source data.
2. **Key-pair auth** — generated an encrypted private/public key pair with
   `openssl`, registered the public key on the Snowflake user via
   `ALTER USER ... SET RSA_PUBLIC_KEY=...`, and kept the private key
   (`snowflake_key.p8`) local only.
3. **dbt project** (`data_pipeline/`) — staging models source TPCH order/line-item
   data, mart models join and summarize it into `fct_orders`.
4. **Airflow project** (`dbt-dag/`) — created with the Astro CLI (`astro dev init`).
5. **Cosmos DAG** (`dbt-dag/dags/dbt_dag.py`) — wraps the dbt project as a DAG:
   - `ProfileConfig` maps dbt's Snowflake profile to an Airflow connection
     (`snowflake_conn`) using key-pair auth, instead of a static `profiles.yml`.
   - `ProjectConfig` points at the dbt project directory.
   - `ExecutionConfig` points at a dedicated dbt virtualenv so dbt's
     dependencies stay isolated from Airflow's.
6. **Snowflake connection** — set up in the Airflow UI (Admin → Connections)
   as `snowflake_conn`, using the encrypted private key file
   (`include/snowflake_key.p8`) rather than a password.
7. **Local run** — `astro dev start` spins up the Airflow containers
   (scheduler, webserver/API server, triggerer, DAG processor, Postgres
   metadata DB) and parses `dbt_dag.py` into individual per-model tasks.
8. **Verification** — confirmed the pipeline end-to-end with
   `SHOW VIEWS`/`SHOW TABLES` and row counts in Snowsight
   (see bottom of `snowflake_setup/setup.sql`).

## Troubleshooting notes

- **New DAG not showing in the UI**: the Airflow webserver can serve a
  stale cached page. Hard-refresh the browser (Ctrl+Shift+R) or restart
  the webserver container.
- **`Database error while listing schemas ... [Errno 2] No such file or
  directory: '***'`**: the `private_key_file` path on the `snowflake_conn`
  connection had extra literal quote characters embedded in the string
  (e.g. `"\"/path/to/key.p8\""` instead of `"/path/to/key.p8"`), so dbt's
  Snowflake connector couldn't open it. Fixed by re-entering the path in
  the connection's `Extra` field without the embedded quotes.

## Running locally

```
cd dbt-dag
astro dev start
```

Airflow UI: http://localhost:8080

## Secrets

Nothing sensitive is committed to this repo:

- `dbt-dag/include/snowflake_key.p8`, `dbt-dag/.env`, and
  `dbt-dag/airflow_settings.yaml` are all in `.gitignore`.
- The live `snowflake_conn` credentials live only in Airflow's local
  Postgres metadata database, not in any tracked file.
