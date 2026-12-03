SELECT name
FROM sys.databases
WHERE name = 'Ecommerce_Retention';

USE Ecommerce_Retention;

SELECT COUNT(*) AS Total_Rows
FROM geolocation;

USE Ecommerce_Retention;
GO

SELECT TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;

SELECT 'customers' AS Table_Name, COUNT(*) AS Total_Rows FROM customers
UNION ALL
SELECT 'orders', COUNT(*) FROM orders
UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL
SELECT 'payments', COUNT(*) FROM payments
UNION ALL
SELECT 'reviews', COUNT(*) FROM reviews
UNION ALL
SELECT 'products', COUNT(*) FROM products
UNION ALL
SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL
SELECT 'geolocation', COUNT(*) FROM geolocation
UNION ALL
SELECT 'category_translation', COUNT(*) FROM category_translation;


/* total orders */

SELECT COUNT(*) AS Total_Orders
FROM orders;

/* delivered order count */

SELECT COUNT(*) AS Delivered_Orders
FROM orders
WHERE order_status = 'delivered';

/* cancelled order */

SELECT COUNT(*) AS Cancelled_Orders
FROM orders
WHERE order_status = 'canceled';

/* cancellation rate % */

SELECT
    COUNT(*) AS Total_Orders,
    SUM(CASE WHEN order_status = 'canceled' THEN 1 ELSE 0 END) AS Cancelled_Orders,
    CAST(
        SUM(CASE WHEN order_status = 'canceled' THEN 1 ELSE 0 END) * 100.0
        / COUNT(*) AS DECIMAL(10,2)
    ) AS Cancellation_Rate_Percentage
FROM orders;

/* Orders by Status */

SELECT
    order_status,
    COUNT(*) AS Total_Orders,
    CAST(
        COUNT(*) * 100.0 / (SELECT COUNT(*) FROM orders)
        AS DECIMAL(10,2)
    ) AS Percentage
FROM orders
GROUP BY order_status
ORDER BY Total_Orders DESC;

/* Total Revenue - Delivered Orders */

SELECT
    SUM(oi.price) AS Total_Revenue
FROM dbo.orders o
JOIN dbo.order_items oi
    ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered';

/* Monthly Revenue Analysis */

SELECT
    YEAR(o.order_purchase_timestamp) AS Order_Year,
    MONTH(o.order_purchase_timestamp) AS Order_Month,
    SUM(oi.price) AS Monthly_Revenue
FROM orders o
JOIN order_items oi
    ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY
    YEAR(o.order_purchase_timestamp),
    MONTH(o.order_purchase_timestamp)
ORDER BY
    Order_Year,
    Order_Month;

/* Average Order Value (AOV) - Delivered Orders */

SELECT
    COUNT(DISTINCT o.order_id) AS Total_Orders,
    SUM(oi.price) AS Total_Revenue,
    CAST(
        SUM(oi.price) * 1.0 / COUNT(DISTINCT o.order_id)
        AS DECIMAL(10,2)
    ) AS Average_Order_Value
FROM dbo.orders o
JOIN dbo.order_items oi
    ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered';

/* Total Unique Customers */

SELECT
    COUNT(DISTINCT customer_unique_id) AS Total_Unique_Customers
FROM customers;

/* : Customers by State */

SELECT
    customer_state,
    COUNT(DISTINCT customer_unique_id) AS Total_Customers
FROM customers
GROUP BY customer_state
ORDER BY Total_Customers DESC;

/* Repeat Customers Count */

SELECT
    COUNT(*) AS Repeat_Customers
FROM (
    SELECT
        c.customer_unique_id,
        COUNT(o.order_id) AS Total_Orders
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
    HAVING COUNT(o.order_id) > 1
) AS RepeatCustomer;

/* One-time Customers */

SELECT
    COUNT(*) AS One_Time_Customers
FROM (
    SELECT
        c.customer_unique_id,
        COUNT(o.order_id) AS Total_Orders
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
    HAVING COUNT(o.order_id) = 1
) AS OneTimeCustomer;

/* repeat purchase rate % */

WITH CustomerOrders AS (
    SELECT
        c.customer_unique_id,
        COUNT(o.order_id) AS Total_Orders
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
),
RepeatCustomers AS (
    SELECT
        COUNT(*) AS Repeat_Customer_Count
    FROM CustomerOrders
    WHERE Total_Orders > 1
)
SELECT
    COUNT(*) AS Total_Customers,
    (SELECT Repeat_Customer_Count FROM RepeatCustomers) AS Repeat_Customers,
    CAST(
        (SELECT Repeat_Customer_Count FROM RepeatCustomers) * 100.0
        / COUNT(*) AS DECIMAL(10,2)
    ) AS Repeat_Purchase_Rate
FROM CustomerOrders;

/* Orders per Customer Analysis */

SELECT
    COUNT(*) AS Total_Customers,
    SUM(Total_Orders) AS Total_Orders,
    CAST(
        AVG(Total_Orders * 1.0)
        AS DECIMAL(10,2)
    ) AS Average_Orders_Per_Customer
FROM (
    SELECT
        c.customer_unique_id,
        COUNT(o.order_id) AS Total_Orders
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
) AS CustomerOrderSummary;



/*Top 10 Customers by Revenue */

SELECT TOP 10
    c.customer_unique_id,
    SUM(oi.price) AS Total_Revenue,
    COUNT(DISTINCT o.order_id) AS Total_Orders
FROM customers c
JOIN orders o
    ON c.customer_id = o.customer_id
JOIN order_items oi
    ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_unique_id
ORDER BY Total_Revenue DESC;

/* Average Revenue per Customer (ARPC) */

SELECT
    COUNT(DISTINCT c.customer_unique_id) AS Total_Customers,
    SUM(oi.price) AS Total_Revenue,
    CAST(
        SUM(oi.price) * 1.0 / COUNT(DISTINCT c.customer_unique_id)
        AS DECIMAL(10,2)
    ) AS Average_Revenue_Per_Customer
FROM customers c
JOIN orders o
    ON c.customer_id = o.customer_id
JOIN order_items oi
    ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered';

/* Top 10 Products by Revenue */

SELECT TOP 10
    product_id,
    SUM(price) AS Total_Revenue,
    COUNT(*) AS Total_Items_Sold
FROM order_items
GROUP BY product_id
ORDER BY Total_Revenue DESC;

/* Top 10 Products by Quantity Sold */

SELECT TOP 10
    product_id,
    COUNT(*) AS Total_Items_Sold
FROM order_items
GROUP BY product_id
ORDER BY Total_Items_Sold DESC;

/* Revenue by Product Category */

SELECT
    p.product_category_name,
    SUM(oi.price) AS Total_Revenue,
    COUNT(*) AS Total_Items_Sold
FROM order_items oi
JOIN products p
    ON oi.product_id = p.product_id
GROUP BY p.product_category_name
ORDER BY Total_Revenue DESC;

/* Revenue by Seller */ 

SELECT TOP 10
    seller_id,
    SUM(price) AS Total_Revenue,
    COUNT(*) AS Total_Items_Sold
FROM order_items
GROUP BY seller_id
ORDER BY Total_Revenue DESC;

/* Payment Type Analysis */

SELECT
    payment_type,
    COUNT(*) AS Total_Payments,
    SUM(payment_value) AS Total_Payment_Amount,
    AVG(payment_value) AS Average_Payment_Amount
FROM payments
GROUP BY payment_type
ORDER BY Total_Payment_Amount DESC;

/* Average Review Score Analysis */

SELECT
    review_score,
    COUNT(*) AS Total_Reviews
FROM reviews
GROUP BY review_score
ORDER BY review_score DESC;

/* Average Review Score by Order Status */

SELECT
    o.order_status,
    AVG(r.review_score) AS Average_Review_Score,
    COUNT(r.review_id) AS Total_Reviews
FROM orders o
JOIN reviews r
    ON o.order_id = r.order_id
GROUP BY o.order_status
ORDER BY Average_Review_Score DESC;

/* Delivery Time Analysis */ 
 
SELECT
    AVG(
        DATEDIFF(
            DAY,
            order_purchase_timestamp,
            order_delivered_customer_date
        ) * 1.0
    ) AS Average_Delivery_Days
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL;

/* On-Time vs Late Delivery Analysis */

SELECT
    COUNT(*) AS Total_Delivered_Orders,
    SUM(
        CASE
            WHEN order_delivered_customer_date <= order_estimated_delivery_date
            THEN 1
            ELSE 0
        END
    ) AS On_Time_Orders,
    SUM(
        CASE
            WHEN order_delivered_customer_date > order_estimated_delivery_date
            THEN 1
            ELSE 0
        END
    ) AS Late_Orders
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
  AND order_estimated_delivery_date IS NOT NULL;

/* Delivery Delay Analysis */

SELECT
    AVG(
        DATEDIFF(
            DAY,
            order_estimated_delivery_date,
            order_delivered_customer_date
        ) * 1.0
    ) AS Average_Delay_Days
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date > order_estimated_delivery_date;

/* Monthly Order Volume Analysis */

SELECT
    YEAR(order_purchase_timestamp) AS Order_Year,
    MONTH(order_purchase_timestamp) AS Order_Month,
    COUNT(order_id) AS Total_Orders
FROM orders
GROUP BY
    YEAR(order_purchase_timestamp),
    MONTH(order_purchase_timestamp)
ORDER BY
    Order_Year,
    Order_Month;

/* Monthly Revenue Trend */

SELECT
    YEAR(o.order_purchase_timestamp) AS Order_Year,
    MONTH(o.order_purchase_timestamp) AS Order_Month,
    SUM(oi.price) AS Monthly_Revenue
FROM orders o
JOIN order_items oi
    ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY
    YEAR(o.order_purchase_timestamp),
    MONTH(o.order_purchase_timestamp)
ORDER BY
    Order_Year,
    Order_Month;



/* Customer Retention Analysis */

WITH CustomerOrders AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS Total_Orders,
        SUM(oi.price) AS Total_Revenue
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    JOIN order_items oi
        ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT
    CASE
        WHEN Total_Orders > 1 THEN 'Repeat Customer'
        ELSE 'One-Time Customer'
    END AS Customer_Type,
    COUNT(*) AS Total_Customers,
    SUM(Total_Revenue) AS Total_Revenue,
    CAST(
        AVG(Total_Revenue) AS DECIMAL(10,2)
    ) AS Average_Revenue_Per_Customer
FROM CustomerOrders
GROUP BY
    CASE
        WHEN Total_Orders > 1 THEN 'Repeat Customer'
        ELSE 'One-Time Customer'
    END;
/* Revenue by State */

SELECT
    c.customer_state,
    SUM(oi.price) AS Total_Revenue,
    COUNT(DISTINCT o.order_id) AS Total_Orders,
    COUNT(DISTINCT c.customer_unique_id) AS Total_Customers
FROM customers c
JOIN orders o
    ON c.customer_id = o.customer_id
JOIN order_items oi
    ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_state
ORDER BY Total_Revenue DESC;



/* Revenue Contribution by Product Category */

SELECT
    p.product_category_name,
    SUM(oi.price) AS Category_Revenue,
    CAST(
        SUM(oi.price) * 100.0 /
        (SELECT SUM(price) FROM order_items)
        AS DECIMAL(10,2)
    ) AS Revenue_Contribution_Percentage
FROM order_items oi
JOIN products p
    ON oi.product_id = p.product_id
GROUP BY p.product_category_name
ORDER BY Category_Revenue DESC;

/* Freight Cost Analysis */

SELECT
    SUM(price) AS Total_Product_Revenue,
    SUM(freight_value) AS Total_Freight_Cost,
    CAST(
        SUM(freight_value) * 100.0 / SUM(price)
        AS DECIMAL(10,2)
    ) AS Freight_Percentage_of_Revenue
FROM order_items;
