USE flipkart_minutes_db;

SELECT 'customers' AS table_name,
       COUNT(*) AS total_records
FROM customers

UNION ALL

SELECT 'products', COUNT(*)
FROM products

UNION ALL

SELECT 'dark_stores', COUNT(*)
FROM dark_stores

UNION ALL

SELECT 'delivery_partners', COUNT(*)
FROM delivery_partners

UNION ALL

SELECT 'orders', COUNT(*)
FROM orders

UNION ALL

SELECT 'order_items', COUNT(*)
FROM order_items

UNION ALL

SELECT 'inventory', COUNT(*)
FROM inventory;

SELECT 'customers' AS table_name,
       COUNT(*) - COUNT(DISTINCT customer_id)
       AS duplicate_records
FROM customers

UNION ALL

SELECT 'products',
       COUNT(*) - COUNT(DISTINCT product_id)
FROM products

UNION ALL

SELECT 'dark_stores',
       COUNT(*) - COUNT(DISTINCT store_id)
FROM dark_stores

UNION ALL

SELECT 'delivery_partners',
       COUNT(*) - COUNT(DISTINCT partner_id)
FROM delivery_partners

UNION ALL

SELECT 'orders',
       COUNT(*) - COUNT(DISTINCT order_id)
FROM orders

UNION ALL

SELECT 'order_items',
       COUNT(*) - COUNT(DISTINCT order_item_id)
FROM order_items

UNION ALL

SELECT 'inventory',
       COUNT(*) - COUNT(DISTINCT inventory_id)
FROM inventory;

SELECT 'Orders - Customers' AS relationship,
       COUNT(*) AS invalid_records
FROM orders o
LEFT JOIN customers c
    ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL

UNION ALL

SELECT 'Orders - Dark Stores', COUNT(*)
FROM orders o
LEFT JOIN dark_stores s
    ON o.store_id = s.store_id
WHERE s.store_id IS NULL

UNION ALL

SELECT 'Orders - Delivery Partners', COUNT(*)
FROM orders o
LEFT JOIN delivery_partners d
    ON o.partner_id = d.partner_id
WHERE o.partner_id IS NOT NULL
  AND d.partner_id IS NULL

UNION ALL

SELECT 'Delivery Partners - Dark Stores', COUNT(*)
FROM delivery_partners d
LEFT JOIN dark_stores s
    ON d.store_id = s.store_id
WHERE s.store_id IS NULL

UNION ALL

SELECT 'Order Items - Orders', COUNT(*)
FROM order_items i
LEFT JOIN orders o
    ON i.order_id = o.order_id
WHERE o.order_id IS NULL

UNION ALL

SELECT 'Order Items - Products', COUNT(*)
FROM order_items i
LEFT JOIN products p
    ON i.product_id = p.product_id
WHERE p.product_id IS NULL

UNION ALL

SELECT 'Inventory - Dark Stores', COUNT(*)
FROM inventory i
LEFT JOIN dark_stores s
    ON i.store_id = s.store_id
WHERE s.store_id IS NULL

UNION ALL

SELECT 'Inventory - Products', COUNT(*)
FROM inventory i
LEFT JOIN products p
    ON i.product_id = p.product_id
WHERE p.product_id IS NULL;

SELECT
    COUNT(*) - COUNT(partner_id)
        AS missing_partner_id,

    COUNT(*) - COUNT(delivery_datetime)
        AS missing_delivery_datetime,

    COUNT(*) - COUNT(actual_delivery_minutes)
        AS missing_delivery_minutes,

    COUNT(*) - COUNT(cancellation_reason)
        AS missing_cancellation_reason,

    COUNT(*) - COUNT(delivery_delay_minutes)
        AS missing_delay_minutes,

    COUNT(*) - COUNT(on_time_delivery_flag)
        AS missing_on_time_flag,

    COUNT(*) - COUNT(contribution_margin_percentage)
        AS missing_contribution_margin

FROM orders;

SELECT COUNT(*) AS invalid_order_amounts
FROM orders o
LEFT JOIN (
    SELECT
        order_id,
        SUM(total_price) AS calculated_amount
    FROM order_items
    GROUP BY order_id
) i
    ON o.order_id = i.order_id
WHERE i.order_id IS NULL
   OR ABS(o.order_amount - i.calculated_amount) > 0.01;
   
SELECT 'Customer City Mismatch' AS validation_check,
       COUNT(*) AS invalid_records
FROM orders o
JOIN customers c
    ON o.customer_id = c.customer_id
JOIN dark_stores s
    ON o.store_id = s.store_id
WHERE c.city <> s.city

UNION ALL

SELECT 'Delivery Partner Store Mismatch', COUNT(*)
FROM orders o
JOIN delivery_partners d
    ON o.partner_id = d.partner_id
WHERE o.store_id <> d.store_id

UNION ALL

SELECT 'Invalid Delivery Duration', COUNT(*)
FROM orders
WHERE order_status = 'Delivered'
AND TIMESTAMPDIFF(
    MINUTE,
    order_datetime,
    delivery_datetime
) <> actual_delivery_minutes

UNION ALL

SELECT 'Cancelled Order Revenue', COUNT(*)
FROM orders
WHERE order_status = 'Cancelled'
AND net_revenue <> 0;

SELECT
    'Net Revenue Mismatch' AS validation_check,
    COUNT(*) AS invalid_records
FROM orders
WHERE order_status = 'Delivered'
AND ABS(
    net_revenue -
    (order_amount - discount + delivery_fee)
) > 0.01

UNION ALL

SELECT 'Contribution Profit Mismatch', COUNT(*)
FROM orders
WHERE order_status = 'Delivered'
AND ABS(
    contribution_profit -
    (net_revenue - total_product_cost - delivery_cost)
) > 0.01

UNION ALL

SELECT 'Inventory Value Mismatch', COUNT(*)
FROM inventory
WHERE ABS(
    inventory_value - (stock_quantity * unit_cost)
) > 0.01

UNION ALL

SELECT 'Wastage Cost Mismatch', COUNT(*)
FROM inventory
WHERE ABS(
    wastage_cost - (wastage_quantity * unit_cost)
) > 0.01;

WITH sql_kpis AS (

    SELECT
        'Total Orders' AS metric,
        COUNT(*) AS sql_value,
        50000 AS python_value
    FROM orders

    UNION ALL

    SELECT 'Delivered Orders',
           COUNT(*), 47000
    FROM orders
    WHERE order_status = 'Delivered'

    UNION ALL

    SELECT 'Cancelled Orders',
           COUNT(*), 3000
    FROM orders
    WHERE order_status = 'Cancelled'

    UNION ALL

    SELECT 'Total Revenue',
           SUM(net_revenue), 47277620.20
    FROM orders

    UNION ALL

    SELECT 'Contribution Profit',
           SUM(contribution_profit), 10415403.50
    FROM orders

    UNION ALL

    SELECT 'Contribution Margin Percentage',
           ROUND(
               SUM(contribution_profit) * 100.0 /
               NULLIF(SUM(net_revenue), 0), 2
           ), 22.03
    FROM orders

    UNION ALL

    SELECT 'On Time Delivery Percentage',
           ROUND(AVG(on_time_delivery_flag) * 100, 2),
           70.15
    FROM orders
    WHERE order_status = 'Delivered'

    UNION ALL

    SELECT 'Average Delivery Minutes',
           ROUND(AVG(actual_delivery_minutes), 2),
           10.63
    FROM orders
    WHERE order_status = 'Delivered'

    UNION ALL

    SELECT 'Total Anomalous Orders',
           SUM(combined_anomaly), 9384
    FROM orders

    UNION ALL

    SELECT 'Inventory Value',
           SUM(inventory_value), 38583007.77
    FROM inventory

    UNION ALL

    SELECT 'Wastage Cost',
           SUM(wastage_cost), 427543.62
    FROM inventory
)

SELECT
    metric,
    ROUND(python_value, 2) AS python_value,
    ROUND(sql_value, 2) AS sql_value,
    ROUND(sql_value - python_value, 2) AS difference,

    CASE
        WHEN ABS(sql_value - python_value) < 0.005
        THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM sql_kpis;