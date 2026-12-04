# Copiar a config/env.sh, editar y ejecutar: source config/env.sh
# Valores de SQL Warehouses > Connection details. Host sin https://.
export DBT_DATABRICKS_HOST='dbc-aac838cd-8215.cloud.databricks.com'
#dbc-aac838cd-8215.cloud.databricks.com
export DBT_DATABRICKS_HTTP_PATH='/sql/1.0/warehouses/32f420727d2138e9'
export DBT_DATABRICKS_CATALOG='termometro_economico'
export DBT_DATABRICKS_SCHEMA='silver'
export DBT_RAW_SCHEMA='bronze'
export DBT_TARGET='dev'
# OAuth abre el navegador. Para PAT, seguir README.md.

# config/env.sh (no se sube a Git)
