{{ config(materialized='table') }}

-- Model: top_5_customers_total_sales_2023
-- Purpose: Identify the top 5 customers by total sales in the year 2023

WITH aggregated AS (
    SELECT
        customer_id,
        SUM(total_sales_amount) AS total_sales_2023
    FROM {{ ref('transformed_sales_data') }} -- Retrieve data for total sales from transformed_sales_data
    WHERE order_year = 2023                  -- Filter sales for 2023
    GROUP BY customer_id                     -- Group sales by customer id 
),

ranked AS (
    SELECT
        a.customer_id,
        c."name" AS customer_name,   -- Join to customer table to get names
        a.total_sales_2023,
		RANK() OVER (ORDER BY a.total_sales_2023 DESC) AS rank
        -- ROW_NUMBER() OVER (ORDER BY a.total_sales_2023 DESC) AS rank
    FROM aggregated a
    LEFT JOIN {{ ref('raw_customer_data') }} c -- Assuming customer_name is in raw_customer_data
        ON a.customer_id = c."id"               -- Join based on common customer id
)

SELECT
    customer_id,
    customer_name,
    total_sales_2023
FROM ranked
WHERE rank <= 5     -- Select only top 5 customers
