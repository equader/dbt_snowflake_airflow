-- create accounts
use role accountadmin;

create warehouse dbt_wh with warehouse_size='x-small';
create database if not exists dbt_db;
create role if not exists dbt_role;

show grants on warehouse dbt_wh;

grant role dbt_role to user <YOUR_USERNAME>;
grant usage on warehouse dbt_wh to role dbt_role;
grant all on database dbt_db to role dbt_role;

use role dbt_role;

create schema if not exists dbt_db.dbt_schema;

-- clean up
use role accountadmin;

drop warehouse if exists dbt_wh;
drop database if exists dbt_db;
drop role if exists dbt_role;


-- in vs
-- pip install dbt
-- dbt init
-- pair key set up
/*
mkdir -p ~/.ssh
cd ~/.ssh

# private key (encrypted — you'll be asked to set a passphrase)
openssl genrsa 2048 | openssl pkcs8 -topk8 -inform PEM -v2 des3 -out snowflake_key.p8

# public key derived from it
openssl rsa -in snowflake_key.p8 -pubout -out snowflake_key.pub
grep -v "^-----" ~/.ssh/snowflake_key.pub | tr -d '\r\n'*/

use role accountadmin;
ALTER USER <YOUR_USERNAME> SET RSA_PUBLIC_KEY='<YOUR_PUBLIC_KEY>';

-- confirm it registered
DESC USER <YOUR_USERNAME>;

--SELECT CURRENT_ORGANIZATION_NAME(), CURRENT_ACCOUNT_NAME(), CURRENT_REGION();

USE ROLE ACCOUNTADMIN;
GRANT IMPORTED PRIVILEGES ON DATABASE SNOWFLAKE_SAMPLE_DATA TO ROLE DBT_ROLE;

SHOW DATABASES LIKE 'SNOWFLAKE_SAMPLE_DATA';
SELECT * FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.ORDERS;
SELECT * FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.LINEITEM;

-- in vscode
-- setup the yml files and a dbt run for tpch_orders.sql which generates the view STG_TPCH_ORDERS
select * from dbt_db.dbt_schema.stg_tpch_orders
select * from DBT_DB.DBT_SCHEMA.STG_TPCH_LINE_ITEMS

-- business logic to create order items table
select * from DBT_DB.DBT_SCHEMA.INT_ORDER_ITEMS
select * from DBT_DB.DBT_SCHEMA.INT_ORDER_ITEMS_SUMMARY
ORDER BY ORDER_KEY
select * from DBT_DB.DBT_SCHEMA.FCT_ORDERS
order by order_key

-- verify DBT and airflow DAG working
SHOW VIEWS IN DBT_DB.DBT_SCHEMA;
SHOW TABLES IN DBT_DB.DBT_SCHEMA;
SELECT COUNT(*) FROM DBT_DB.DBT_SCHEMA.FCT_ORDERS;

ALTER USER <YOUR_USERNAME> SET TIMEZONE = 'Australia/Sydney';

SELECT table_name, table_type, created, last_altered, row_count
FROM DBT_DB.INFORMATION_SCHEMA.TABLES
WHERE table_schema = 'DBT_SCHEMA'
ORDER BY last_altered DESC;
