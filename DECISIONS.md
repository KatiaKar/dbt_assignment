### Setting Up Your Environment:
#### Step 1: WSL installation
Installation of windows subsystem for linux with the following commands:

```console
# Create folder for a new distro
mkdir D:\WSL\Ubuntu

# Download WSL image under https://ubuntu.com/desktop/wsl and store it under WSL directory
# Import the .wsl image as a new WSL distro
wsl --import Ubuntu D:\WSL\Ubuntu D:\WSL\ubuntu-24.04.3-wsl-amd64.wsl --version 2
```

#### Step 2: Create a database named: 
In the Snowflake under Projects-> Workspace -> database.sql, I perfomed the following 
query for creating the database:
```console
CREATE DATABASE home_assignment;
```

#### Step 3:Install dbt and configure it to connect to your Snowflake account.

```console
# Install and Use python virtual environment
apt install python3.12-venv
python3 -m venv dbt-env
source dbt-env/bin/activate 
```

```console
# Install snowflake
pip install dbt-snowflake
```

```console
# Check the snowflake installation 
dbt --version
pip list | grep dbt
```

```console
# Create a folder for dbt project
mkdir my_task
cd my_task
```

```console
# Initialize dbt project
dbt init dbt_assignment
```

```console
# Cofiguration of dbt for snowflake
# Firstly, create the following file
chmod 700 ~/.dbt
~/.dbt/profiles.yml
```

```console
# Content of profiles.yml the file as follows:
# Information was taken by snowflake UI
    outputs:
      dev:
        type: snowflake
        threads: 4
        account: PSOLJUI-DD80445
        database: HOME_ASSIGNMENT
        user: KATIA
        password:  <my password>
        schema:    PUBLIC
        warehouse: COMPUTE_WH
        role: ACCOUNTADMIN
    target: dev
```

```console
# Test the connection with snowflake by using the following command
cd /mnt/d/my_task/dbt_assignment
dbt debug --profile dbt_assignment --target dev
```

#### Step 4: Data Ingestion
###### [4.1] Place .csv files for sales and customer under ../data folder
```console
# add data folder
cd /mnt/d/my_task/dbt_assignment
mkdir -p data
# copy .csv files
data/sales.csv
data/customer.csv
mv data/sales.csv data/raw_sales_data.csv
mv data/customer.csv data/raw_customer_data.csv
```
###### [4.2] Configure seeds behavior under dbt_project.yml
```console
# Global seed config
.......................
seed-paths: ["data"]        # CSV files are in 'data/'
.......................
seeds:
  dbt_assignment:
    +quote_columns: true
    +schema: PUBLIC
```
###### [4.3] Run dbt seed
```console
# loads static CSV files located in project's data/ directory directly into the data warehouse as tables.
cd /mnt/d/my_task/dbt_assignment
dbt seed --profile dbt_assignment --target dev
```
###### [4.4] Perform queries on Snowflake to check that tables were added under the warehouse.
```console
SELECT * FROM HOME_ASSIGNMENT.PUBLIC_PUBLIC.RAW_SALES_DATA;
SELECT * FROM HOME_ASSIGNMENT.PUBLIC_PUBLIC.RAW_CUSTOMER_DATA;
```
#### Step 5: Data Transformation
###### [5.1] Create a dbt model for the data transformation
```console
# Model was stored under the following directory
dbt_assignment/models/transformed_sales_data.sql
```
```console
# transformed_sales_data.sql is as follows:
{{ config(materialized='table') }}

WITH base AS (
    SELECT
        CAST("order_id" AS INTEGER)        AS order_id,
        CAST("customer_id" AS INTEGER)     AS customer_id,
        CAST("order_date" AS DATE)         AS order_date,
        CAST("product_id" AS INTEGER)      AS product_id,
        "product_name"                     AS product_name,                   
        CAST("quantity" AS INTEGER)        AS quantity,
        CAST("price" AS NUMBER(10,2)) AS unit_price
    FROM {{ ref('raw_sales_data') }}
),

transformed AS (
    SELECT
        order_id,
        customer_id,
        order_date,

        -- Date breakdown
        EXTRACT(year  FROM order_date) AS order_year,
        EXTRACT(month FROM order_date) AS order_month,
        EXTRACT(day   FROM order_date) AS order_day,

        product_id,
        product_name,
        quantity,
        unit_price,

        -- Total sales per order line
        (quantity * unit_price) AS total_sales_amount
    FROM base
)

SELECT *
FROM transformed
```
###### [5.2] Run the model
```console
cd /mnt/d/my_task/dbt_assignment
dbt run --profile dbt_assignment --target dev
```
###### [5.3] Verify in Snowflake

```console
SELECT * FROM HOME_ASSIGNMENT.PUBLIC.TRANSFORMED_SALES_DATA;
```

#### Step 6: SQL Query: What are the top 5 products by total sales amount in the year 2023?
###### [6.1] Create a dbt model for the query

```console
# dbt model were added under the following file
models/top_5_products_2023.sql
```
```console
# SQL query includes:
{{ config(materialized='table') }}

WITH aggregated AS (
    SELECT
        product_id,
        product_name,
        SUM(total_sales_amount) AS total_sales_2023
    FROM {{ ref('transformed_sales_data') }}
    WHERE order_year = 2023
    GROUP BY product_id, product_name
),

ranked AS (
    SELECT
        product_id,
        product_name,
        total_sales_2023,
        ROW_NUMBER() OVER (ORDER BY total_sales_2023 DESC) AS rank
    FROM aggregated
)

SELECT
    product_id,
    product_name,
    total_sales_2023
FROM ranked
WHERE rank <= 5 
```

###### [6.2] Run the model
```console
cd /mnt/d/my_task/dbt_assignment
dbt run --select top_5_products_2023 --profile dbt_assignment --target dev
```

###### [6.3] Verify in Snowflake
```console
USE DATABASE HOME_ASSIGNMENT;
USE SCHEMA PUBLIC;

SELECT * 
FROM TOP_5_PRODUCTS_2023;
```

#### Step 7: SQL Query:What are the names of the top 5 customers by total sales amount in the year 2023?
###### [7.1] Create a dbt model for the query
```console
# dbt model were added under the following file
models/top_5_customers_total_sales_2023.sql
```
```console
# SQL query includes:
{{ config(materialized='table') }}

WITH aggregated AS (
    SELECT
        customer_id,
        SUM(total_sales_amount) AS total_sales_2023
    FROM {{ ref('transformed_sales_data') }}
    WHERE order_year = 2023                  
    GROUP BY customer_id                     
),

ranked AS (
    SELECT
        a.customer_id,
        c."name" AS customer_name,   -- Join to customer table to get names
        a.total_sales_2023,
        RANK() OVER (ORDER BY a.total_sales_2023 DESC) AS rank
    FROM aggregated a
    LEFT JOIN {{ ref('raw_customer_data') }} c 
        ON a.customer_id = c."id"               
)

SELECT
    customer_id,
    customer_name,
    total_sales_2023
FROM ranked
WHERE rank <= 5     
```
###### [7.2] Run the model
```console
cd /mnt/d/my_task/dbt_assignment
dbt run --select top_5_customers_total_sales_2023 --profile dbt_assignment --target dev
```

###### [7.3] Verify in Snowflake
```console
USE DATABASE HOME_ASSIGNMENT;
USE SCHEMA PUBLIC;

SELECT *
FROM PUBLIC.TOP_5_CUSTOMERS_TOTAL_SALES_2023
LIMIT 10;
```
#### Step 8: SQL Query:What is the average order value for each month in the year 2023?
```console
# I perfomed this query directly to the snowflake workspace
# This query is stored under Queries/Query_3_AVG_value.sql
SELECT
    EXTRACT(MONTH FROM order_date) AS order_month,
    AVG(total_sales_amount) AS avg_order_value
FROM PUBLIC.TRANSFORMED_SALES_DATA
WHERE order_date >= '2023-01-01'
  AND order_date < '2024-01-01'
GROUP BY EXTRACT(MONTH FROM order_date)
ORDER BY order_month;
```

#### Step 9: SQL Query:Which customer had the highest order volume in the month of October 2023?
```console
# I perfomed this query directly to the snowflake workspace
# This query is stored under Queries/Query_4_customer_highest_order.sql
SELECT
    c."name" AS customer_name,
    SUM(t.quantity) AS total_quantity
FROM PUBLIC.TRANSFORMED_SALES_DATA t
JOIN PUBLIC_PUBLIC.RAW_CUSTOMER_DATA c
    ON t.customer_id = c."id"
WHERE t.order_year = 2023
  AND t.order_month = 10
GROUP BY c."name"
QUALIFY ROW_NUMBER() OVER (ORDER BY SUM(t.quantity) DESC) = 1;
```
