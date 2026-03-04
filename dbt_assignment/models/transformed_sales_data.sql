{{ config(materialized='table') }}

-- Model: transformed_sales_data
-- Purpose: Transform raw_sales_data into analytics-ready structured format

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
