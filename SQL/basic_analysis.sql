USE flipkart_minutes_db;

SELECT
    COUNT(*) AS total_orders,

    SUM(order_status = 'Delivered')
        AS delivered_orders,

    SUM(order_status = 'Cancelled')
        AS cancelled_orders,

    ROUND(
        SUM(order_status = 'Cancelled')
        * 100.0 / COUNT(*), 2
    ) AS cancellation_rate,

    ROUND(SUM(net_revenue), 2)
        AS total_revenue,

    ROUND(SUM(gross_profit), 2)
        AS gross_profit,

    ROUND(SUM(contribution_profit), 2)
        AS contribution_profit,

    ROUND(
        SUM(contribution_profit) * 100.0 /
        NULLIF(SUM(net_revenue), 0), 2
    ) AS contribution_margin,

    ROUND(
        SUM(net_revenue) /
        NULLIF(SUM(order_status = 'Delivered'), 0), 2
    ) AS average_order_value

FROM orders;

SELECT
    COUNT(DISTINCT c.customer_id)
        AS registered_customers,

    COUNT(DISTINCT o.customer_id)
        AS purchasing_customers,

    COUNT(DISTINCT c.customer_id)
    - COUNT(DISTINCT o.customer_id)
        AS non_purchasing_customers,

    ROUND(
        COUNT(DISTINCT o.customer_id) * 100.0 /
        NULLIF(COUNT(DISTINCT c.customer_id), 0), 2
    ) AS customer_activation_rate

FROM customers c
LEFT JOIN orders o
    ON c.customer_id = o.customer_id
    AND o.order_status = 'Delivered';
    
SELECT
    COUNT(*) AS delivered_orders,

    SUM(on_time_delivery_flag)
        AS on_time_orders,

    SUM(on_time_delivery_flag = 0)
        AS delayed_orders,

    ROUND(AVG(actual_delivery_minutes), 2)
        AS avg_delivery_minutes,

    ROUND(AVG(on_time_delivery_flag) * 100, 2)
        AS on_time_delivery_rate,

    ROUND(AVG(delivery_delay_minutes), 2)
        AS avg_delay_minutes,

    SUM(excessive_delay_flag)
        AS excessive_delay_orders

FROM orders
WHERE order_status = 'Delivered';

SELECT
    COUNT(*) AS total_inventory_records,

    SUM(stock_quantity)
        AS total_available_units,

    SUM(wastage_quantity)
        AS total_wasted_units,

    SUM(out_of_stock_flag)
        AS out_of_stock_records,

    SUM(low_stock_flag)
        AS low_stock_records,

    SUM(overstock_flag)
        AS overstock_records,

    SUM(reorder_required_flag)
        AS reorder_required_records,

    ROUND(SUM(inventory_value), 2)
        AS total_inventory_value,

    ROUND(SUM(wastage_cost), 2)
        AS total_wastage_cost,

    ROUND(AVG(out_of_stock_flag) * 100, 2)
        AS stockout_rate

FROM inventory;

SELECT
    COUNT(*) AS total_orders,

    SUM(order_amount_outlier)
        AS amount_outliers,

    SUM(delivery_time_outlier)
        AS delivery_outliers,

    SUM(excessive_delay_flag)
        AS excessive_delays,

    SUM(high_discount_flag)
        AS high_discount_orders,

    SUM(loss_making_order_flag)
        AS loss_making_orders,

    SUM(combined_anomaly)
        AS total_anomalous_orders,

    ROUND(AVG(combined_anomaly) * 100, 2)
        AS anomaly_rate

FROM orders;