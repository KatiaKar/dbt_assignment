{{ config(materialized='table') }}

-- Model: top_5_products_2023
-- Purpose: What are the top 5 products by total sales amount in the year 2023
-- Use table for fast reuse in case of downstream analysis and dashboards.

-- Aggregate sales per product for 2023
WITH aggregated AS (
    SELECT
        product_id,   -- Unique identifier for the product
        product_name, -- Product name 
        SUM(total_sales_amount) AS total_sales_2023 -- Total sales for the product in 2023
    FROM {{ ref('transformed_sales_data') }} -- Retrieve data for total sales from transformed_sales_data
    WHERE order_year = 2023 -- Filter only 2023 sales
    GROUP BY product_id, product_name -- Group by product name and id to get the total sales
),

-- Rank products by total sales in descending order
ranked AS (
    SELECT
        product_id,
        product_name,
        total_sales_2023,
        ROW_NUMBER() OVER (ORDER BY total_sales_2023 DESC) AS rank
    FROM aggregated
)

-- Select only the top 5 products
SELECT
    product_id,
    product_name,
    total_sales_2023
FROM ranked
WHERE rank <= 5 -- keep only the first 5 elements

