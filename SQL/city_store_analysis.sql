USE flipkart_minutes_db;

SELECT
    s.city,
    COUNT(DISTINCT s.store_id) AS total_stores,
    COUNT(o.order_id) AS total_orders,
    SUM(o.order_status = 'Delivered') AS delivered_orders,
    SUM(o.order_status = 'Cancelled') AS cancelled_orders,
    ROUND(SUM(o.net_revenue), 2) AS total_revenue,
    ROUND(SUM(o.contribution_profit), 2) AS total_profit,
    ROUND(
        SUM(o.contribution_profit) * 100.0 /
        NULLIF(SUM(o.net_revenue), 0), 2
    ) AS profit_margin
FROM dark_stores s
JOIN orders o
    ON s.store_id = o.store_id
GROUP BY s.city
ORDER BY total_revenue DESC;

WITH city_sales AS (
    SELECT
        s.city,
        SUM(o.net_revenue) AS revenue
    FROM orders o
    JOIN dark_stores s
        ON o.store_id = s.store_id
    GROUP BY s.city
)

SELECT
    city,
    ROUND(revenue, 2) AS total_revenue,
    ROUND(
        revenue * 100.0 /
        NULLIF(SUM(revenue) OVER (), 0), 2
    ) AS revenue_contribution,
    DENSE_RANK() OVER (
        ORDER BY revenue DESC
    ) AS city_rank
FROM city_sales
ORDER BY city_rank;

SELECT
    s.city,
    COUNT(*) AS delivered_orders,
    SUM(o.on_time_delivery_flag) AS on_time_orders,
    SUM(o.on_time_delivery_flag = 0) AS delayed_orders,
    ROUND(
        AVG(o.actual_delivery_minutes), 2
    ) AS avg_delivery_minutes,
    ROUND(
        AVG(o.on_time_delivery_flag) * 100, 2
    ) AS on_time_delivery_rate,
    SUM(o.excessive_delay_flag) AS excessive_delays
FROM orders o
JOIN dark_stores s
    ON o.store_id = s.store_id
WHERE o.order_status = 'Delivered'
GROUP BY s.city
ORDER BY on_time_delivery_rate DESC;

WITH store_performance AS (
    SELECT
        s.store_id,
        s.store_name,
        s.city,
        COUNT(o.order_id) AS total_orders,
        SUM(o.order_status = 'Delivered') AS delivered_orders,
        SUM(o.net_revenue) AS revenue,
        SUM(o.contribution_profit) AS profit
    FROM dark_stores s
    JOIN orders o
        ON s.store_id = o.store_id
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
    delivered_orders,
    ROUND(revenue, 2) AS total_revenue,
    ROUND(profit, 2) AS total_profit,
    DENSE_RANK() OVER (
        ORDER BY revenue DESC
    ) AS overall_rank,
    DENSE_RANK() OVER (
        PARTITION BY city
        ORDER BY revenue DESC
    ) AS city_rank
FROM store_performance
ORDER BY overall_rank;

WITH store_sales AS (
    SELECT
        s.store_id,
        s.store_name,
        s.city,
        SUM(o.net_revenue) AS revenue,
        SUM(o.contribution_profit) AS profit
    FROM dark_stores s
    JOIN orders o
        ON s.store_id = o.store_id
    GROUP BY
        s.store_id,
        s.store_name,
        s.city
),

ranked_stores AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY city
            ORDER BY revenue DESC, store_id
        ) AS store_rank
    FROM store_sales
)

SELECT
    city,
    store_id,
    store_name,
    ROUND(revenue, 2) AS total_revenue,
    ROUND(profit, 2) AS total_profit,
    store_rank
FROM ranked_stores
WHERE store_rank <= 3
ORDER BY city, store_rank;

SELECT
    s.store_id,
    s.store_name,
    s.city,
    s.store_capacity,
    SUM(i.stock_quantity) AS occupied_capacity,

    s.store_capacity - SUM(i.stock_quantity)
        AS available_capacity,

    ROUND(
        SUM(i.stock_quantity) * 100.0 /
        NULLIF(s.store_capacity, 0), 2
    ) AS capacity_utilization_percentage

FROM dark_stores s
JOIN inventory i
    ON s.store_id = i.store_id
GROUP BY
    s.store_id,
    s.store_name,
    s.city,
    s.store_capacity
ORDER BY capacity_utilization_percentage DESC;

SELECT
    s.city,
    COUNT(*) AS total_orders,
    SUM(o.order_status = 'Cancelled') AS cancelled_orders,
    ROUND(
        SUM(o.order_status = 'Cancelled')
        * 100.0 / COUNT(*), 2
    ) AS cancellation_rate,
    ROUND(
        SUM(o.lost_sales_value), 2
    ) AS potential_lost_sales
FROM orders o
JOIN dark_stores s
    ON o.store_id = s.store_id
GROUP BY s.city
ORDER BY cancellation_rate DESC;

WITH reference_date AS (
    SELECT MAX(order_date) AS analysis_date
    FROM orders
)

SELECT
    s.store_id,
    s.store_name,
    s.city,
    s.opening_date,

    DATEDIFF(r.analysis_date, s.opening_date) + 1
        AS operational_days,

    ROUND(SUM(o.net_revenue), 2)
        AS total_revenue,

    ROUND(
        SUM(o.net_revenue) /
        NULLIF(
            DATEDIFF(r.analysis_date, s.opening_date) + 1,
            0
        ), 2
    ) AS revenue_per_day

FROM dark_stores s
JOIN orders o
    ON s.store_id = o.store_id
CROSS JOIN reference_date r
GROUP BY
    s.store_id,
    s.store_name,
    s.city,
    s.opening_date,
    r.analysis_date
ORDER BY revenue_per_day DESC;