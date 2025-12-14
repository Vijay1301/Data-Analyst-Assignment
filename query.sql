-- A1. Data understanding
-- List using tables
SELECT name
FROM sqlite_master
WHERE type = 'table'
  AND name IN (
	  'orders',
	  'customers',
	  'order_items',
	  'order_payments',
	  'products'
  );
		
		
-- For each table Data
-- Table 1
-- Number Of Rows
select count(*) as total_rows from orders;

-- Number Of Columns
SELECT COUNT(*) AS number_of_columns
FROM pragma_table_info('orders');

-- Sample 5 Rows
SELECT * FROM orders 
LIMIT 5;



-- Table 2
-- Number Of Rows
select count(*) as total_rows from customers;

-- Number Of Columns
SELECT COUNT(*) AS number_of_columns
FROM pragma_table_info('customers');

-- Sample 5 Rows
SELECT * FROM customers 
LIMIT 5;


-- Table 3
-- Number Of Rows
select count(*) as total_rows from order_items;

-- Number Of Columns
SELECT COUNT(*) AS number_of_columns
FROM pragma_table_info('order_items');

-- Sample 5 Rows
SELECT * FROM order_items 
LIMIT 5;


-- Table 4
-- Number Of Rows
select count(*) as total_rows from order_payments;

-- Number Of Columns
SELECT COUNT(*) AS number_of_columns
FROM pragma_table_info('order_payments');

-- Sample 5 Rows
SELECT * FROM order_payments 
LIMIT 5;



-- Table 5
-- Number Of Rows
select count(*) as total_rows from products;

-- Number Of Columns
SELECT COUNT(*) AS number_of_columns
FROM pragma_table_info('products');

-- Sample 5 Rows
SELECT * FROM products 
LIMIT 5;


-- 2.	Identify keys & relationships

-- orders joins to customers using:
-- orders.customer_id = customers.customer_id

-- orders joins to order_items using:
-- orders.order_id = order_items.order_id

-- order_items joins to products using:
-- order_items.product_id = products.product_id

-- orders joins to order_payments using:
-- orders.order_id = order_payments.order_id



-- A2. Build an analysis-ready table
-- Orders Enriched Table
-- =========================
-- Requirements:
-- 1. One row represents one order item.
-- 2. Only finished or near-finished orders are included.
-- 3. Excluded statuses: cancelled, unavailable, created, processing.
-- 4. Included statuses: delivered, shipped, invoiced, approved.
-- 5. order_purchase_date is derived from order_purchase_timestamp.


DROP TABLE IF EXISTS orders_enriched;

CREATE TABLE orders_enriched AS
SELECT
    o.order_id,
    o.order_purchase_timestamp,
    DATE(o.order_purchase_timestamp) AS order_purchase_date,
    o.customer_id,
    c.customer_state,
    oi.product_id,
    p.product_category_name,
    oi.price,
    oi.freight_value,
    pay.payment_type,
    pay.payment_value,
    o.order_status
FROM orders o
JOIN customers c
    ON o.customer_id = c.customer_id
JOIN order_items oi
    ON o.order_id = oi.order_id
JOIN products p
    ON oi.product_id = p.product_id
LEFT JOIN order_payments pay
    ON o.order_id = pay.order_id
WHERE o.order_status IN (
    'delivered',
    'shipped',
    'invoiced',
    'approved'
);

SELECT DISTINCT order_status FROM orders_enriched;

SELECT * FROM orders_enriched
LIMIT 10;


-- A3. Basic KPIs
-- 1.	Overall KPIs (for the whole dataset)
SELECT
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(payment_value), 2) AS total_revenue,
    ROUND(SUM(payment_value) * 1.0 / COUNT(DISTINCT order_id), 2) AS avg_order_value,
    MIN(order_purchase_date) AS start_date,
    MAX(order_purchase_date) AS end_date
FROM orders_enriched;

-- 2.Yearly summary
CREATE TABLE yearly_summary AS
SELECT
    STRFTIME('%Y', order_purchase_date) AS year,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(payment_value), 2) AS total_revenue,
    ROUND(SUM(payment_value) * 1.0 / COUNT(DISTINCT order_id), 2) AS avg_order_value
FROM orders_enriched	
GROUP BY year
ORDER BY year;

SELECT * FROM yearly_summary;


-- A4. Sales trend over time
-- monthly aggregate table
CREATE TABLE monthly_sales AS
SELECT
    STRFTIME('%Y-%m', order_purchase_date) AS year_month,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(payment_value), 2) AS total_revenue,
    ROUND(SUM(payment_value) * 1.0 / COUNT(DISTINCT order_id), 2) AS avg_order_value
FROM orders_enriched
GROUP BY year_month
ORDER BY year_month;

SELECT * FROM monthly_sales;


-- A5. Product category performance
-- Revenue definition:
-- total_revenue is calculated using payment_value
-- to remain consistent with previous KPI calculations.

DROP TABLE IF EXISTS category_performance;

CREATE TABLE category_performance AS
SELECT
    product_category_name,
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(*) AS total_items,
    ROUND(SUM(payment_value), 2) AS total_revenue,
    ROUND(AVG(price), 2) AS avg_price
FROM orders_enriched
GROUP BY product_category_name;



SELECT * FROM category_performance
ORDER BY total_revenue DESC
LIMIT 10;


-- A6. State-level performance
CREATE TABLE state_performance AS
SELECT
    customer_state,
    COUNT(DISTINCT customer_id) AS unique_customers,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(payment_value), 2) AS total_revenue,
    ROUND(SUM(payment_value) * 1.0 / COUNT(DISTINCT order_id), 2) AS avg_order_value
FROM orders_enriched
GROUP BY customer_state;


SELECT * FROM state_performance
ORDER BY total_revenue DESC;


-- A7. Delivery performance (basic)
DROP TABLE IF EXISTS delivery_summary_by_state;

CREATE TABLE delivery_summary_by_state AS
SELECT
    c.customer_state,
    ROUND(AVG(
        JULIANDAY(o.order_delivered_customer_date) -
        JULIANDAY(o.order_purchase_timestamp)
    ), 2) AS avg_delivery_time_days,
    ROUND(AVG(
        JULIANDAY(o.order_estimated_delivery_date) -
        JULIANDAY(o.order_purchase_timestamp)
    ), 2) AS avg_estimated_delivery_days
FROM orders o
JOIN customers c
    ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
  AND o.order_estimated_delivery_date IS NOT NULL
GROUP BY c.customer_state;


SELECT * FROM delivery_summary_by_state;
