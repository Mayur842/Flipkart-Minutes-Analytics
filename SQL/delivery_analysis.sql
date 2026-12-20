USE flipkart_minutes_db;

SELECT
    COUNT(*) AS delivered_orders,

    SUM(on_time_delivery_flag = 1)
        AS on_time_orders,

    SUM(on_time_delivery_flag = 0)
        AS delayed_orders,

    ROUND(
        AVG(on_time_delivery_flag) * 100, 2
    ) AS on_time_percentage,

    ROUND(
        AVG(actual_delivery_minutes), 2
    ) AS avg_delivery_minutes,

    MIN(actual_delivery_minutes)
        AS fastest_delivery,

    MAX(actual_delivery_minutes)
        AS slowest_delivery,

    ROUND(
        AVG(delivery_delay_minutes), 2
    ) AS avg_delay_minutes,

    SUM(excessive_delay_flag)
        AS excessive_delays

FROM orders
WHERE order_status = 'Delivered';

SELECT
    delivery_performance,

    COUNT(*) AS total_orders,

    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 2
    ) AS order_percentage,

    ROUND(
        AVG(actual_delivery_minutes), 2
    ) AS avg_delivery_minutes,

    ROUND(
        AVG(delivery_delay_minutes), 2
    ) AS avg_delay_minutes

FROM orders
WHERE order_status = 'Delivered'

GROUP BY delivery_performance
ORDER BY avg_delivery_minutes;

WITH partner_performance AS (
    SELECT
        d.partner_id,
        d.partner_name,
        s.city,
        d.vehicle_type,

        COUNT(o.order_id) AS delivered_orders,

        ROUND(
            AVG(o.actual_delivery_minutes), 2
        ) AS avg_delivery_minutes,

        ROUND(
            AVG(o.on_time_delivery_flag) * 100, 2
        ) AS on_time_percentage,

        SUM(o.excessive_delay_flag)
            AS excessive_delays

    FROM delivery_partners d
    JOIN orders o
        ON d.partner_id = o.partner_id
    JOIN dark_stores s
        ON d.store_id = s.store_id

    WHERE o.order_status = 'Delivered'

    GROUP BY
        d.partner_id,
        d.partner_name,
        s.city,
        d.vehicle_type

    HAVING COUNT(o.order_id) >= 30
)

SELECT
    *,

    DENSE_RANK() OVER (
        ORDER BY
            on_time_percentage DESC,
            avg_delivery_minutes ASC
    ) AS partner_rank

FROM partner_performance
ORDER BY partner_rank, partner_id;

SELECT
    d.vehicle_type,

    COUNT(DISTINCT d.partner_id)
        AS total_partners,

    COUNT(o.order_id)
        AS delivered_orders,

    ROUND(
        AVG(o.actual_delivery_minutes), 2
    ) AS avg_delivery_minutes,

    ROUND(
        AVG(o.on_time_delivery_flag) * 100, 2
    ) AS on_time_percentage,

    ROUND(
        SUM(o.delivery_cost), 2
    ) AS total_delivery_cost,

    ROUND(
        AVG(o.delivery_cost), 2
    ) AS avg_delivery_cost

FROM orders o
JOIN delivery_partners d
    ON o.partner_id = d.partner_id

WHERE o.order_status = 'Delivered'

GROUP BY d.vehicle_type
ORDER BY on_time_percentage DESC;

SELECT
    order_hour,

    COUNT(*) AS delivered_orders,

    SUM(on_time_delivery_flag = 0)
        AS delayed_orders,

    ROUND(
        AVG(actual_delivery_minutes), 2
    ) AS avg_delivery_minutes,

    ROUND(
        AVG(on_time_delivery_flag) * 100, 2
    ) AS on_time_percentage,

    ROUND(
        AVG(1 - on_time_delivery_flag) * 100, 2
    ) AS delay_percentage,

    SUM(excessive_delay_flag)
        AS excessive_delays

FROM orders
WHERE order_status = 'Delivered'

GROUP BY order_hour
ORDER BY order_hour;

SELECT
    CASE
        WHEN peak_hour_flag = 1
            THEN 'Peak Hours'
        ELSE 'Non-Peak Hours'
    END AS hour_type,

    COUNT(*) AS delivered_orders,

    ROUND(
        AVG(actual_delivery_minutes), 2
    ) AS avg_delivery_minutes,

    ROUND(
        AVG(on_time_delivery_flag) * 100, 2
    ) AS on_time_percentage,

    ROUND(
        AVG(delivery_delay_minutes), 2
    ) AS avg_delay_minutes,

    SUM(excessive_delay_flag)
        AS excessive_delays,

    ROUND(
        AVG(excessive_delay_flag) * 100, 2
    ) AS excessive_delay_percentage

FROM orders
WHERE order_status = 'Delivered'

GROUP BY hour_type
ORDER BY delivered_orders DESC;

WITH delivery_distribution AS (
    SELECT
        actual_delivery_minutes,

        CUME_DIST() OVER (
            ORDER BY actual_delivery_minutes
        ) AS cumulative_probability

    FROM orders
    WHERE order_status = 'Delivered'
)

SELECT
    MIN(
        CASE
            WHEN cumulative_probability >= 0.50
            THEN actual_delivery_minutes
        END
    ) AS P50,

    MIN(
        CASE
            WHEN cumulative_probability >= 0.90
            THEN actual_delivery_minutes
        END
    ) AS P90,

    MIN(
        CASE
            WHEN cumulative_probability >= 0.95
            THEN actual_delivery_minutes
        END
    ) AS P95,

    MIN(
        CASE
            WHEN cumulative_probability >= 0.99
            THEN actual_delivery_minutes
        END
    ) AS P99

FROM delivery_distribution;

SELECT
    s.city,

    COUNT(*) AS delivered_orders,

    ROUND(
        SUM(o.net_revenue), 2
    ) AS total_revenue,

    ROUND(
        SUM(o.delivery_cost), 2
    ) AS total_delivery_cost,

    ROUND(
        AVG(o.delivery_cost), 2
    ) AS cost_per_delivery,

    ROUND(
        SUM(o.delivery_fee), 2
    ) AS delivery_fee_collected,

    ROUND(
        SUM(o.delivery_cost) -
        SUM(o.delivery_fee), 2
    ) AS net_delivery_cost,

    ROUND(
        SUM(o.delivery_cost) * 100.0 /
        NULLIF(SUM(o.net_revenue), 0), 2
    ) AS delivery_cost_percentage

FROM orders o
JOIN dark_stores s
    ON o.store_id = s.store_id

WHERE o.order_status = 'Delivered'

GROUP BY s.city
ORDER BY delivery_cost_percentage DESC;

SELECT
    order_year_month,

    COUNT(*) AS delivered_orders,

    SUM(on_time_delivery_flag = 1)
        AS on_time_orders,

    SUM(on_time_delivery_flag = 0)
        AS delayed_orders,

    ROUND(
        AVG(on_time_delivery_flag) * 100, 2
    ) AS on_time_percentage,

    ROUND(
        AVG(actual_delivery_minutes), 2
    ) AS avg_delivery_minutes,

    SUM(excessive_delay_flag)
        AS excessive_delays

FROM orders
WHERE order_status = 'Delivered'

GROUP BY order_year_month
ORDER BY order_year_month;

SELECT
    COUNT(*) AS delivered_orders,

    SUM(on_time_delivery_flag = 1)
        AS on_time_orders,

    SUM(on_time_delivery_flag = 0)
        AS delayed_orders,

    SUM(excessive_delay_flag)
        AS excessive_delays,

    ROUND(
        SUM(delivery_cost), 2
    ) AS total_delivery_cost,

    SUM(
        CASE
            WHEN actual_delivery_minutes IS NULL
              OR actual_delivery_minutes <= 0
            THEN 1
            ELSE 0
        END
    ) AS invalid_delivery_times,

    SUM(
        CASE
            WHEN on_time_delivery_flag IS NULL
              OR on_time_delivery_flag <>
                (actual_delivery_minutes
                    <= promised_delivery_minutes)
            THEN 1
            ELSE 0
        END
    ) AS invalid_sla_flags

FROM orders
WHERE order_status = 'Delivered';