USE flipkart_minutes_db;

SELECT
    table_type,
    COUNT(*) AS total_objects

FROM information_schema.tables

WHERE table_schema = 'flipkart_minutes_db'

GROUP BY table_type;

SELECT
    table_name AS view_name

FROM information_schema.views

WHERE table_schema = 'flipkart_minutes_db'

ORDER BY table_name;

SELECT
    view_name,
    actual_rows,
    expected_rows,

    CASE
        WHEN actual_rows = expected_rows
            THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM (

    SELECT
        'Executive KPIs' AS view_name,
        COUNT(*) AS actual_rows,
        1 AS expected_rows
    FROM vw_executive_kpis

    UNION ALL

    SELECT 'Order Details', COUNT(*), 50000
    FROM vw_order_details

    UNION ALL

    SELECT 'Product Performance', COUNT(*), 1000
    FROM vw_product_performance

    UNION ALL

    SELECT 'Store Performance', COUNT(*), 50
    FROM vw_store_performance

    UNION ALL

    SELECT 'Customer Performance', COUNT(*), 10000
    FROM vw_customer_performance

    UNION ALL

    SELECT 'Delivery Performance', COUNT(*), 300
    FROM vw_delivery_performance

    UNION ALL

    SELECT 'Inventory Details', COUNT(*), 10000
    FROM vw_inventory_details

    UNION ALL

    SELECT 'Order Anomalies', COUNT(*), 9384
    FROM vw_order_anomalies

    UNION ALL

    SELECT 'Inventory Anomalies', COUNT(*), 3354
    FROM vw_inventory_anomalies

    UNION ALL

    SELECT 'Customer RFM', COUNT(*), 8769
    FROM vw_customer_rfm

    UNION ALL

    SELECT 'Cohort Customers',
        SUM(cohort_size), 8769
    FROM vw_cohort_retention
    WHERE month_number = 0

    UNION ALL

    SELECT 'Daily Sales',
        COUNT(*),
        (SELECT COUNT(DISTINCT order_date)
         FROM orders)
    FROM vw_daily_sales

    UNION ALL

    SELECT 'Monthly Performance',
        COUNT(*),
        (SELECT COUNT(DISTINCT order_year_month)
         FROM orders)
    FROM vw_monthly_performance

    UNION ALL

    SELECT 'Cohort Activity Customers',
        COUNT(DISTINCT customer_id), 8769
    FROM vw_customer_cohort_activity

) AS validation;

WITH financial_validation AS (

    SELECT
        'Orders Table' AS data_source,
        SUM(net_revenue) AS revenue,
        SUM(contribution_profit) AS profit
    FROM orders

    UNION ALL

    SELECT
        'Executive KPI View',
        total_revenue,
        contribution_profit
    FROM vw_executive_kpis

    UNION ALL

    SELECT
        'Daily Sales View',
        SUM(total_revenue),
        SUM(contribution_profit)
    FROM vw_daily_sales

    UNION ALL

    SELECT
        'Monthly Performance View',
        SUM(total_revenue),
        SUM(contribution_profit)
    FROM vw_monthly_performance

    UNION ALL

    SELECT
        'Store Performance View',
        SUM(total_revenue),
        SUM(contribution_profit)
    FROM vw_store_performance

    UNION ALL

    SELECT
        'Customer Performance View',
        SUM(total_revenue),
        SUM(contribution_profit)
    FROM vw_customer_performance

    UNION ALL

    SELECT
        'Order Details View',
        SUM(net_revenue),
        SUM(contribution_profit)
    FROM vw_order_details
)

SELECT
    data_source,

    ROUND(revenue, 2) AS total_revenue,

    ROUND(profit, 2) AS contribution_profit,

    ROUND(revenue - 47277620.20, 2)
        AS revenue_difference,

    ROUND(profit - 10415403.50, 2)
        AS profit_difference,

    CASE
        WHEN ABS(revenue - 47277620.20) <= 0.01
         AND ABS(profit - 10415403.50) <= 0.01
        THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM financial_validation;

SELECT
    'Customers' AS dataset,
    COUNT(*) AS total_records
FROM customers

UNION ALL

SELECT 'Products', COUNT(*)
FROM products

UNION ALL

SELECT 'Dark Stores', COUNT(*)
FROM dark_stores

UNION ALL

SELECT 'Delivery Partners', COUNT(*)
FROM delivery_partners

UNION ALL

SELECT 'Orders', COUNT(*)
FROM orders

UNION ALL

SELECT 'Order Items', COUNT(*)
FROM order_items

UNION ALL

SELECT 'Inventory', COUNT(*)
FROM inventory

UNION ALL

SELECT 'TOTAL RECORDS',
    (SELECT COUNT(*) FROM customers) +
    (SELECT COUNT(*) FROM products) +
    (SELECT COUNT(*) FROM dark_stores) +
    (SELECT COUNT(*) FROM delivery_partners) +
    (SELECT COUNT(*) FROM orders) +
    (SELECT COUNT(*) FROM order_items) +
    (SELECT COUNT(*) FROM inventory);