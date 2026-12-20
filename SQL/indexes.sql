USE flipkart_minutes_db;

SELECT
    TABLE_NAME,
    INDEX_NAME,
    COLUMN_NAME,
    SEQ_IN_INDEX,
    NON_UNIQUE
FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = 'flipkart_minutes_db'
ORDER BY TABLE_NAME, INDEX_NAME, SEQ_IN_INDEX;

EXPLAIN ANALYZE
SELECT
    order_date,
    SUM(net_revenue) AS revenue
FROM orders
WHERE order_date >= '2026-12-01'
  AND order_date < '2027-01-01'
GROUP BY order_date;

CREATE INDEX idx_customers_city
ON customers(city);

CREATE INDEX idx_products_category
ON products(category);

CREATE INDEX idx_stores_city
ON dark_stores(city);

CREATE INDEX idx_orders_date
ON orders(order_date);

CREATE INDEX idx_orders_status_date
ON orders(order_status, order_date);

CREATE INDEX idx_orders_store_date
ON orders(store_id, order_date);

CREATE INDEX idx_orders_customer_date
ON orders(customer_id, order_date);

CREATE INDEX idx_orders_partner_date
ON orders(partner_id, order_date);

CREATE INDEX idx_orders_anomaly_date
ON orders(combined_anomaly, order_date);

CREATE INDEX idx_inventory_status
ON inventory(stock_status);

CREATE INDEX idx_inventory_reorder
ON inventory(reorder_required_flag);

ANALYZE TABLE
    customers,
    products,
    dark_stores,
    delivery_partners,
    orders,
    order_items,
    inventory;
    
EXPLAIN ANALYZE
SELECT
    order_date,
    SUM(net_revenue) AS revenue
FROM orders
WHERE order_date >= '2026-12-01'
  AND order_date < '2027-01-01'
GROUP BY order_date;

SELECT
    TABLE_NAME AS table_name,
    COUNT(DISTINCT INDEX_NAME) AS total_indexes
FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = 'flipkart_minutes_db'
GROUP BY TABLE_NAME
ORDER BY TABLE_NAME;

SELECT
    COUNT(DISTINCT TABLE_NAME, INDEX_NAME)
        AS analytical_indexes
FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = 'flipkart_minutes_db'
AND LEFT(INDEX_NAME, 4) = 'idx_';

USE flipkart_minutes_db;

SELECT
    TABLE_NAME,
    INDEX_NAME,
    COLUMN_NAME,
    SEQ_IN_INDEX
FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = 'flipkart_minutes_db'
AND LEFT(INDEX_NAME, 4) = 'idx_'
ORDER BY TABLE_NAME, INDEX_NAME, SEQ_IN_INDEX;

USE flipkart_minutes_db;

CREATE INDEX idx_orders_date
ON orders(order_date);

CREATE INDEX idx_orders_status_date
ON orders(order_status, order_date);

CREATE INDEX idx_orders_store_date
ON orders(store_id, order_date);

CREATE INDEX idx_orders_customer_date
ON orders(customer_id, order_date);

CREATE INDEX idx_orders_partner_date
ON orders(partner_id, order_date);

CREATE INDEX idx_inventory_status
ON inventory(stock_status);

ANALYZE TABLE
    customers,
    products,
    dark_stores,
    delivery_partners,
    orders,
    order_items,
    inventory;
    
SELECT
    COUNT(DISTINCT TABLE_NAME, INDEX_NAME)
        AS analytical_indexes
FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = 'flipkart_minutes_db'
AND LEFT(INDEX_NAME, 4) = 'idx_';

EXPLAIN ANALYZE
SELECT
    order_date,
    SUM(net_revenue) AS revenue
FROM orders
WHERE order_date >= '2026-12-01'
  AND order_date < '2027-01-01'
GROUP BY order_date;