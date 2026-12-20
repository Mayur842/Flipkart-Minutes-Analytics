USE flipkart_minutes_db;

CREATE OR REPLACE VIEW vw_executive_kpis AS

SELECT
    COUNT(*) AS total_orders,

    SUM(order_status = 'Delivered')
        AS delivered_orders,

    SUM(order_status = 'Cancelled')
        AS cancelled_orders,

    ROUND(
        AVG(order_status = 'Cancelled') * 100, 2
    ) AS cancellation_rate,

    ROUND(SUM(net_revenue), 2)
        AS total_revenue,

    ROUND(SUM(contribution_profit), 2)
        AS contribution_profit,

    ROUND(
        SUM(contribution_profit) * 100.0 /
        NULLIF(SUM(net_revenue), 0), 2
    ) AS contribution_margin,

    ROUND(
        SUM(net_revenue) /
        NULLIF(SUM(order_status = 'Delivered'), 0),
        2
    ) AS average_order_value,

    ROUND(
        AVG(on_time_delivery_flag) * 100, 2
    ) AS on_time_percentage,

    ROUND(
        AVG(actual_delivery_minutes), 2
    ) AS avg_delivery_minutes,

    SUM(combined_anomaly)
        AS anomalous_orders,

    ROUND(
        AVG(combined_anomaly) * 100, 2
    ) AS anomaly_percentage

FROM orders;

SELECT * FROM vw_executive_kpis;

CREATE OR REPLACE VIEW vw_order_details AS

SELECT
    o.*,

    c.customer_name,
    c.gender,
    c.age,
    c.age_group,

    s.store_name,
    s.city,
    s.area,

    d.partner_name,
    d.vehicle_type

FROM orders o

JOIN customers c
    ON o.customer_id = c.customer_id

JOIN dark_stores s
    ON o.store_id = s.store_id

LEFT JOIN delivery_partners d
    ON o.partner_id = d.partner_id;
    
    SELECT COUNT(*) FROM vw_order_details;
    
CREATE OR REPLACE VIEW vw_daily_sales AS

SELECT
    order_date,
    order_year,
    order_month,
    order_year_month,

    COUNT(*) AS total_orders,

    SUM(order_status = 'Delivered')
        AS delivered_orders,

    SUM(order_status = 'Cancelled')
        AS cancelled_orders,

    ROUND(SUM(net_revenue), 2)
        AS total_revenue,

    ROUND(SUM(contribution_profit), 2)
        AS contribution_profit,

    ROUND(
        SUM(contribution_profit) * 100.0 /
        NULLIF(SUM(net_revenue), 0), 2
    ) AS contribution_margin,

    ROUND(
        SUM(net_revenue) /
        NULLIF(SUM(order_status = 'Delivered'), 0),
        2
    ) AS average_order_value,

    SUM(combined_anomaly)
        AS anomalous_orders

FROM orders

GROUP BY
    order_date,
    order_year,
    order_month,
    order_year_month;
    
SELECT *
FROM vw_daily_sales
ORDER BY order_date DESC;

CREATE OR REPLACE VIEW vw_monthly_performance AS

SELECT
    order_year_month,

    COUNT(*) AS total_orders,

    SUM(order_status = 'Delivered')
        AS delivered_orders,

    SUM(order_status = 'Cancelled')
        AS cancelled_orders,

    ROUND(SUM(net_revenue), 2)
        AS total_revenue,

    ROUND(
        SUM(
            CASE
                WHEN order_status = 'Delivered'
                THEN total_product_cost
                ELSE 0
            END
        ), 2
    ) AS total_cogs,

    ROUND(SUM(delivery_cost), 2)
        AS delivery_cost,

    ROUND(SUM(contribution_profit), 2)
        AS contribution_profit,

    ROUND(
        SUM(contribution_profit) * 100.0 /
        NULLIF(SUM(net_revenue), 0), 2
    ) AS contribution_margin,

    ROUND(
        AVG(on_time_delivery_flag) * 100, 2
    ) AS on_time_percentage,

    ROUND(
        AVG(actual_delivery_minutes), 2
    ) AS avg_delivery_minutes,

    SUM(combined_anomaly)
        AS anomalous_orders,

    ROUND(
        AVG(combined_anomaly) * 100, 2
    ) AS anomaly_percentage

FROM orders
GROUP BY order_year_month;

SELECT *
FROM vw_monthly_performance
ORDER BY order_year_month;

CREATE OR REPLACE VIEW vw_product_performance AS

SELECT
    p.product_id,
    p.product_name,
    p.category,
    p.subcategory,
    p.brand,

    COUNT(DISTINCT o.order_id)
        AS total_orders,

    SUM(i.quantity)
        AS units_sold,

    ROUND(SUM(i.total_price), 2)
        AS gross_sales,

    ROUND(SUM(i.total_product_cost), 2)
        AS product_cost,

    ROUND(
        SUM(
            i.total_price *
            o.discount /
            NULLIF(o.order_amount, 0)
        ), 2
    ) AS allocated_discount,

    ROUND(
        SUM(
            i.total_price -
            i.total_product_cost -
            (
                i.total_price *
                o.discount /
                NULLIF(o.order_amount, 0)
            )
        ), 2
    ) AS product_gross_profit

FROM order_items i

JOIN products p
    ON i.product_id = p.product_id

JOIN orders o
    ON i.order_id = o.order_id

WHERE o.order_status = 'Delivered'

GROUP BY
    p.product_id,
    p.product_name,
    p.category,
    p.subcategory,
    p.brand;
    
    SELECT COUNT(*) FROM vw_product_performance;
    
    CREATE OR REPLACE VIEW vw_store_performance AS

SELECT
    s.store_id,
    s.store_name,
    s.city,
    s.area,

    COUNT(o.order_id)
        AS total_orders,

    SUM(o.order_status = 'Delivered')
        AS delivered_orders,

    SUM(o.order_status = 'Cancelled')
        AS cancelled_orders,

    ROUND(SUM(o.net_revenue), 2)
        AS total_revenue,

    ROUND(SUM(o.contribution_profit), 2)
        AS contribution_profit,

    ROUND(
        SUM(o.contribution_profit) * 100.0 /
        NULLIF(SUM(o.net_revenue), 0), 2
    ) AS contribution_margin,

    ROUND(
        AVG(o.on_time_delivery_flag) * 100, 2
    ) AS on_time_percentage,

    ROUND(
        AVG(o.actual_delivery_minutes), 2
    ) AS avg_delivery_minutes,

    SUM(o.combined_anomaly)
        AS anomalous_orders,

    ROUND(
        AVG(o.combined_anomaly) * 100, 2
    ) AS anomaly_percentage

FROM dark_stores s

JOIN orders o
    ON s.store_id = o.store_id

GROUP BY
    s.store_id,
    s.store_name,
    s.city,
    s.area;
    
SELECT COUNT(*) FROM vw_store_performance;

CREATE OR REPLACE VIEW vw_customer_performance AS

SELECT
    c.customer_id,
    c.customer_name,
    c.gender,
    c.age,
    c.age_group,
    c.city,
    c.registration_date,

    COUNT(o.order_id)
        AS delivered_orders,

    COALESCE(SUM(o.net_revenue), 0)
        AS total_revenue,

    COALESCE(SUM(o.contribution_profit), 0)
        AS contribution_profit,

    ROUND(
        AVG(o.net_revenue), 2
    ) AS average_order_value,

    MIN(o.order_date)
        AS first_purchase_date,

    MAX(o.order_date)
        AS last_purchase_date,

    CASE
        WHEN COUNT(o.order_id) = 0
            THEN 'No Purchase'

        WHEN COUNT(o.order_id) = 1
            THEN 'One-Time'

        WHEN COUNT(o.order_id) <= 5
            THEN 'Occasional'

        WHEN COUNT(o.order_id) <= 10
            THEN 'Regular'

        ELSE 'Frequent'

    END AS purchase_segment

FROM customers c

LEFT JOIN orders o
    ON c.customer_id = o.customer_id
    AND o.order_status = 'Delivered'

GROUP BY
    c.customer_id,
    c.customer_name,
    c.gender,
    c.age,
    c.age_group,
    c.city,
    c.registration_date;
    
SELECT COUNT(*) FROM vw_customer_performance;

CREATE OR REPLACE VIEW vw_delivery_performance AS

SELECT
    d.partner_id,
    d.partner_name,
    d.vehicle_type,
    d.store_id,
    s.city,

    COUNT(o.order_id)
        AS delivered_orders,

    COALESCE(
        SUM(o.on_time_delivery_flag = 1), 0
    ) AS on_time_orders,

    COALESCE(
        SUM(o.on_time_delivery_flag = 0), 0
    ) AS delayed_orders,

    ROUND(
        AVG(o.on_time_delivery_flag) * 100, 2
    ) AS on_time_percentage,

    ROUND(
        AVG(o.actual_delivery_minutes), 2
    ) AS avg_delivery_minutes,

    COALESCE(
        SUM(o.excessive_delay_flag), 0
    ) AS excessive_delays,

    COALESCE(
        SUM(o.delivery_cost), 0
    ) AS total_delivery_cost,

    ROUND(
        AVG(o.delivery_cost), 2
    ) AS cost_per_delivery

FROM delivery_partners d

JOIN dark_stores s
    ON d.store_id = s.store_id

LEFT JOIN orders o
    ON d.partner_id = o.partner_id
    AND o.order_status = 'Delivered'

GROUP BY
    d.partner_id,
    d.partner_name,
    d.vehicle_type,
    d.store_id,
    s.city;
    
SELECT COUNT(*) FROM vw_delivery_performance;

CREATE OR REPLACE VIEW vw_inventory_details AS

SELECT
    i.*,

    p.product_name,
    p.category,
    p.subcategory,
    p.brand,
    p.is_perishable,

    s.store_name,
    s.city,
    s.area,

    ROUND(
        i.suggested_reorder_quantity *
        i.unit_cost, 2
    ) AS estimated_reorder_cost,

    CASE
        WHEN i.stock_quantity = 0
            THEN 'Critical'

        WHEN i.reorder_required_flag = 1
            AND i.stock_quantity <=
                i.reorder_level * 0.5
            THEN 'High'

        WHEN i.reorder_required_flag = 1
            THEN 'Medium'

        ELSE 'No Reorder Required'

    END AS reorder_priority

FROM inventory i

JOIN products p
    ON i.product_id = p.product_id

JOIN dark_stores s
    ON i.store_id = s.store_id;
    
SELECT COUNT(*) FROM vw_inventory_details;

CREATE OR REPLACE VIEW vw_inventory_anomalies AS

SELECT
    v.*,

    (
        out_of_stock_flag +
        low_stock_flag +
        overstock_flag +
        wastage_outlier_flag
    ) AS inventory_anomaly_count,

    CASE
        WHEN out_of_stock_flag = 1
            THEN 'Critical'

        WHEN low_stock_flag = 1
            AND wastage_outlier_flag = 1
            THEN 'High'

        WHEN wastage_outlier_flag = 1
            THEN 'High'

        WHEN low_stock_flag = 1
            THEN 'Medium'

        WHEN overstock_flag = 1
            THEN 'Medium'

        ELSE 'Normal'

    END AS inventory_risk_level

FROM vw_inventory_details v

WHERE out_of_stock_flag = 1
   OR low_stock_flag = 1
   OR overstock_flag = 1
   OR wastage_outlier_flag = 1;
   
SELECT COUNT(*) FROM vw_inventory_anomalies;