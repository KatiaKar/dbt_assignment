-- Purpose: Calculate the average order value for each month in the year 2023
SELECT
    EXTRACT(MONTH FROM order_date) AS order_month, -- Extract month number (1-12) from order_date
    AVG(total_sales_amount) AS avg_order_value -- Compute average sales amount for all orders in that month
FROM PUBLIC.TRANSFORMED_SALES_DATA -- Use the transformed sales data table
WHERE order_date >= '2023-01-01' -- Include only orders from Jan 1, 2023
  AND order_date < '2024-01-01' -- Exclude orders from 2024 (only full year 2023)
GROUP BY EXTRACT(MONTH FROM order_date) -- Aggregate by month
ORDER BY order_month; -- Display results chronologically by month

