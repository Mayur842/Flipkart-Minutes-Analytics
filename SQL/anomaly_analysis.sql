USE flipkart_minutes_db;

SELECT
    COUNT(*) AS total_orders,

    SUM(order_amount_outlier)
        AS amount_outliers,

    SUM(delivery_time_outlier)
        AS delivery_time_outliers,

    SUM(excessive_delay_flag)
        AS excessive_delays,

    SUM(high_discount_flag)
        AS high_discount_orders,

    SUM(loss_making_order_flag)
        AS loss_making_orders,

    SUM(combined_anomaly)
        AS anomalous_orders,

    COUNT(*) - SUM(combined_anomaly)
        AS normal_orders,

    ROUND(
        AVG(combined_anomaly) * 100, 2
    ) AS anomaly_percentage

FROM orders;

WITH anomaly_types AS (

    SELECT
        'Order Amount Outlier' AS anomaly_type,
        COUNT(*) AS eligible_orders,
        SUM(order_amount_outlier) AS anomaly_count
    FROM orders

    UNION ALL

    SELECT
        'Delivery Time Outlier',
        COUNT(*),
        SUM(delivery_time_outlier)
    FROM orders
    WHERE order_status = 'Delivered'

    UNION ALL

    SELECT
        'Excessive Delivery Delay',
        COUNT(*),
        SUM(excessive_delay_flag)
    FROM orders
    WHERE order_status = 'Delivered'

    UNION ALL

    SELECT
        'High Discount',
        COUNT(*),
        SUM(high_discount_flag)
    FROM orders

    UNION ALL

    SELECT
        'Loss Making',
        COUNT(*),
        SUM(loss_making_order_flag)
    FROM orders
    WHERE order_status = 'Delivered'
)

SELECT
    anomaly_type,
    eligible_orders,
    anomaly_count,

    ROUND(
        anomaly_count * 100.0 /
        NULLIF(eligible_orders, 0), 2
    ) AS anomaly_percentage

FROM anomaly_types
ORDER BY anomaly_count DESC;

WITH risk_classification AS (
    SELECT
        order_id,
        net_revenue,
        contribution_profit,
        anomaly_count,

        CASE
            WHEN anomaly_count >= 4
                THEN 'Critical Risk'

            WHEN anomaly_count = 3
                THEN 'High Risk'

            WHEN anomaly_count = 2
                THEN 'Medium Risk'

            WHEN anomaly_count = 1
                THEN 'Low Risk'

            ELSE 'Normal'

        END AS risk_level

    FROM orders
)

SELECT
    risk_level,

    COUNT(*) AS total_orders,

    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 2
    ) AS order_percentage,

    ROUND(SUM(net_revenue), 2)
        AS total_revenue,

    ROUND(SUM(contribution_profit), 2)
        AS contribution_profit

FROM risk_classification
GROUP BY risk_level

ORDER BY
    CASE risk_level
        WHEN 'Critical Risk' THEN 1
        WHEN 'High Risk' THEN 2
        WHEN 'Medium Risk' THEN 3
        WHEN 'Low Risk' THEN 4
        ELSE 5
    END;
    
WITH city_risk AS (
    SELECT
        s.city,

        COUNT(*) AS total_orders,

        SUM(o.combined_anomaly)
            AS anomalous_orders,

        SUM(o.order_amount_outlier)
            AS amount_outliers,

        SUM(o.delivery_time_outlier)
            AS delivery_outliers,

        SUM(o.high_discount_flag)
            AS high_discount_orders,

        SUM(o.loss_making_order_flag)
            AS loss_making_orders,

        AVG(o.combined_anomaly) * 100
            AS anomaly_rate

    FROM orders o
    JOIN dark_stores s
        ON o.store_id = s.store_id

    GROUP BY s.city
)

SELECT
    city,
    total_orders,
    anomalous_orders,
    amount_outliers,
    delivery_outliers,
    high_discount_orders,
    loss_making_orders,

    ROUND(anomaly_rate, 2)
        AS anomaly_percentage,

    DENSE_RANK() OVER (
        ORDER BY anomaly_rate DESC
    ) AS risk_rank

FROM city_risk
ORDER BY risk_rank;

WITH store_risk AS (
    SELECT
        s.store_id,
        s.store_name,
        s.city,

        COUNT(*) AS total_orders,

        SUM(o.combined_anomaly)
            AS anomalous_orders,

        AVG(o.combined_anomaly) * 100
            AS anomaly_rate,

        SUM(o.excessive_delay_flag)
            AS excessive_delays,

        SUM(o.loss_making_order_flag)
            AS loss_making_orders

    FROM orders o
    JOIN dark_stores s
        ON o.store_id = s.store_id

    GROUP BY
        s.store_id,
        s.store_name,
        s.city
)

SELECT
    store_id,
    store_name,
    city,
    total_orders,
    anomalous_orders,

    ROUND(anomaly_rate, 2)
        AS anomaly_percentage,

    excessive_delays,
    loss_making_orders,

    DENSE_RANK() OVER (
        ORDER BY anomaly_rate DESC
    ) AS risk_rank

FROM store_risk
ORDER BY risk_rank, store_id;

SELECT
    order_year_month,

    COUNT(*) AS total_orders,

    SUM(combined_anomaly)
        AS anomalous_orders,

    ROUND(
        AVG(combined_anomaly) * 100, 2
    ) AS anomaly_percentage,

    SUM(order_amount_outlier)
        AS amount_outliers,

    SUM(delivery_time_outlier)
        AS delivery_outliers,

    SUM(high_discount_flag)
        AS high_discount_orders,

    SUM(loss_making_order_flag)
        AS loss_making_orders

FROM orders

GROUP BY order_year_month
ORDER BY order_year_month;

SELECT
    CASE
        WHEN combined_anomaly = 1
            THEN 'Anomalous Orders'
        ELSE 'Normal Orders'
    END AS order_type,

    COUNT(*) AS delivered_orders,

    ROUND(SUM(net_revenue), 2)
        AS total_revenue,

    ROUND(SUM(contribution_profit), 2)
        AS contribution_profit,

    ROUND(
        SUM(contribution_profit) * 100.0 /
        NULLIF(SUM(net_revenue), 0), 2
    ) AS contribution_margin,

    ROUND(AVG(contribution_profit), 2)
        AS avg_profit_per_order,

    SUM(loss_making_order_flag)
        AS loss_making_orders,

    ROUND(
        SUM(
            CASE
                WHEN contribution_profit < 0
                THEN ABS(contribution_profit)
                ELSE 0
            END
        ), 2
    ) AS total_loss

FROM orders
WHERE order_status = 'Delivered'

GROUP BY order_type
ORDER BY total_revenue DESC;

WITH anomaly_combinations AS (
    SELECT
        CONCAT_WS(
            ' + ',

            IF(
                order_amount_outlier = 1,
                'Amount Outlier', NULL
            ),

            IF(
                delivery_time_outlier = 1,
                'Delivery Outlier', NULL
            ),

            IF(
                excessive_delay_flag = 1,
                'Excessive Delay', NULL
            ),

            IF(
                high_discount_flag = 1,
                'High Discount', NULL
            ),

            IF(
                loss_making_order_flag = 1,
                'Loss Making', NULL
            )

        ) AS anomaly_combination,

        net_revenue,
        contribution_profit

    FROM orders
    WHERE combined_anomaly = 1
)

SELECT
    anomaly_combination,

    COUNT(*) AS total_orders,

    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 2
    ) AS anomaly_share,

    ROUND(SUM(net_revenue), 2)
        AS total_revenue,

    ROUND(SUM(contribution_profit), 2)
        AS contribution_profit

FROM anomaly_combinations

GROUP BY anomaly_combination
ORDER BY total_orders DESC;

SELECT
    o.order_id,
    o.order_date,
    s.city,
    s.store_name,
    o.order_status,
    o.order_amount,
    o.discount_percentage,
    o.actual_delivery_minutes,
    o.net_revenue,
    o.contribution_profit,
    o.order_amount_outlier,
    o.delivery_time_outlier,
    o.excessive_delay_flag,
    o.high_discount_flag,
    o.loss_making_order_flag,
    o.anomaly_count,

    CASE
        WHEN o.anomaly_count >= 4
            THEN 'Critical Risk'
        ELSE 'High Risk'
    END AS risk_level

FROM orders o

JOIN dark_stores s
    ON o.store_id = s.store_id

WHERE o.anomaly_count >= 3

ORDER BY
    o.anomaly_count DESC,
    o.contribution_profit ASC,
    o.order_id

LIMIT 100;

SELECT
    COUNT(*) AS inventory_records,

    SUM(out_of_stock_flag)
        AS out_of_stock_records,

    SUM(low_stock_flag)
        AS low_stock_records,

    SUM(overstock_flag)
        AS overstock_records,

    SUM(wastage_outlier_flag)
        AS wastage_outliers,

    SUM(
        CASE
            WHEN out_of_stock_flag = 1
              OR low_stock_flag = 1
              OR overstock_flag = 1
              OR wastage_outlier_flag = 1
            THEN 1
            ELSE 0
        END
    ) AS anomalous_inventory_records,

    ROUND(
        AVG(
            CASE
                WHEN out_of_stock_flag = 1
                  OR low_stock_flag = 1
                  OR overstock_flag = 1
                  OR wastage_outlier_flag = 1
                THEN 1
                ELSE 0
            END
        ) * 100, 2
    ) AS inventory_anomaly_percentage

FROM inventory;

CREATE OR REPLACE VIEW vw_order_anomalies AS

SELECT
    o.order_id,
    o.order_date,
    o.order_year_month,
    o.customer_id,
    o.store_id,
    o.partner_id,
    s.city,
    s.store_name,
    o.order_status,
    o.payment_method,
    o.order_amount,
    o.discount_percentage,
    o.actual_delivery_minutes,
    o.delivery_delay_minutes,
    o.net_revenue,
    o.contribution_profit,
    o.order_amount_outlier,
    o.delivery_time_outlier,
    o.excessive_delay_flag,
    o.high_discount_flag,
    o.loss_making_order_flag,
    o.anomaly_count,
    o.combined_anomaly,

    CASE
        WHEN o.anomaly_count >= 4
            THEN 'Critical Risk'

        WHEN o.anomaly_count = 3
            THEN 'High Risk'

        WHEN o.anomaly_count = 2
            THEN 'Medium Risk'

        WHEN o.anomaly_count = 1
            THEN 'Low Risk'

        ELSE 'Normal'

    END AS risk_level

FROM orders o

JOIN dark_stores s
    ON o.store_id = s.store_id

WHERE o.combined_anomaly = 1;

SELECT COUNT(*) AS total_anomalous_orders
FROM vw_order_anomalies;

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
        AS anomalous_orders,

    ROUND(
        AVG(combined_anomaly) * 100, 2
    ) AS anomaly_percentage,

    SUM(
        CASE
            WHEN anomaly_count <>
                (
                    order_amount_outlier +
                    delivery_time_outlier +
                    excessive_delay_flag +
                    high_discount_flag +
                    loss_making_order_flag
                )
            THEN 1
            ELSE 0
        END
    ) AS invalid_anomaly_counts,

    SUM(
        CASE
            WHEN combined_anomaly <>
                (anomaly_count > 0)
            THEN 1
            ELSE 0
        END
    ) AS invalid_combined_flags,

    SUM(
        CASE
            WHEN anomaly_count NOT BETWEEN 0 AND 5
            THEN 1
            ELSE 0
        END
    ) AS invalid_risk_scores

FROM orders;