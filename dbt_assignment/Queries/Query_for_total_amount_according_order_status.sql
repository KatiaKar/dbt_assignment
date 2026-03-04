USE DATABASE HOME_ASSIGNMENT;
USE SCHEMA PUBLIC;

SELECT
    TO_VARCHAR(t.order_date, 'YYYY-MM') AS year_month,

    -- Total amount sales for completed orders
    SUM(CASE 
            WHEN o."order_status" = 'Completed' 
            THEN t.total_sales_amount 
            ELSE 0 
        END) AS complete_amount,

    -- Total amount sales for pending orders
    SUM(CASE 
            WHEN o."order_status" = 'Pending' 
            THEN t.total_sales_amount 
            ELSE 0 
        END) AS pending_amount,
    
    -- Total amount sales for pending orders
    SUM(CASE 
            WHEN o."order_status" = 'Cancelled' 
            THEN t.total_sales_amount 
            ELSE 0 
        END) AS canceled_amount
FROM PUBLIC.TRANSFORMED_SALES_DATA t
JOIN PUBLIC_PUBLIC.RAW_SALES_DATA o
    ON t.order_id = o."order_id"
GROUP BY year_month
ORDER BY year_month;