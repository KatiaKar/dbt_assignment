-- Purpose: Find the customer with the highest order volume (quantity) in October 2023
SELECT
    c."name" AS customer_name, -- Get customer name from customer table
    SUM(t.quantity) AS total_quantity -- Total quantity ordered by each customer
FROM PUBLIC.TRANSFORMED_SALES_DATA t
JOIN PUBLIC_PUBLIC.RAW_CUSTOMER_DATA c -- Join to customer table to get customer names
    ON t.customer_id = c."id"
WHERE t.order_year = 2023 -- Filter only sales in 2023
  AND t.order_month = 10 -- Filter only sales in October
GROUP BY c."name" -- Aggregate total quantity per customer
QUALIFY ROW_NUMBER() OVER (ORDER BY SUM(t.quantity) DESC) = 1; -- Rank customers by total quantity and return only the top-ranked customer

