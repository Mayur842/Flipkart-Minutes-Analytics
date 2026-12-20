USE flipkart_minutes_db;

WITH customer_orders AS (
    SELECT
        customer_id,
        COUNT(*) AS total_orders
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
)

SELECT
    COUNT(*) AS purchasing_customers,

    SUM(total_orders = 1)
        AS one_time_customers,

    SUM(total_orders > 1)
        AS repeat_customers,

    ROUND(
        SUM(total_orders > 1) * 100.0 /
        NULLIF(COUNT(*), 0), 2
    ) AS repeat_customer_rate,

    ROUND(AVG(total_orders), 2)
        AS avg_purchase_frequency

FROM customer_orders;

WITH customer_frequency AS (
    SELECT
        c.customer_id,
        COUNT(o.order_id) AS total_orders
    FROM customers c
    LEFT JOIN orders o
        ON c.customer_id = o.customer_id
        AND o.order_status = 'Delivered'
    GROUP BY c.customer_id
),

customer_segments AS (
    SELECT
        customer_id,
        CASE
            WHEN total_orders = 0 THEN 'No Purchase'
            WHEN total_orders = 1 THEN 'One-Time'
            WHEN total_orders <= 5 THEN 'Occasional'
            WHEN total_orders <= 10 THEN 'Regular'
            ELSE 'Frequent'
        END AS customer_segment
    FROM customer_frequency
)

SELECT
    customer_segment,
    COUNT(*) AS total_customers,

    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 2
    ) AS customer_percentage

FROM customer_segments
GROUP BY customer_segment
ORDER BY total_customers DESC;

SELECT
    c.customer_id,
    c.customer_name,
    c.city,
    COUNT(o.order_id) AS total_orders,
    ROUND(SUM(o.net_revenue), 2) AS total_spending,
    ROUND(AVG(o.net_revenue), 2) AS avg_order_value,
    ROUND(SUM(o.contribution_profit), 2)
        AS contribution_profit,

    DENSE_RANK() OVER (
        ORDER BY SUM(o.net_revenue) DESC
    ) AS customer_rank

FROM customers c
JOIN orders o
    ON c.customer_id = o.customer_id
WHERE o.order_status = 'Delivered'
GROUP BY
    c.customer_id,
    c.customer_name,
    c.city
ORDER BY total_spending DESC, c.customer_id
LIMIT 10;

SELECT
    c.age_group,
    COUNT(DISTINCT c.customer_id)
        AS purchasing_customers,

    COUNT(o.order_id) AS total_orders,

    ROUND(SUM(o.net_revenue), 2)
        AS total_revenue,

    ROUND(AVG(o.net_revenue), 2)
        AS avg_order_value,

    ROUND(
        SUM(o.net_revenue) /
        NULLIF(COUNT(DISTINCT c.customer_id), 0),
        2
    ) AS revenue_per_customer

FROM customers c
JOIN orders o
    ON c.customer_id = o.customer_id
WHERE o.order_status = 'Delivered'
GROUP BY c.age_group
ORDER BY total_revenue DESC;

SELECT
    c.gender,
    COUNT(DISTINCT c.customer_id)
        AS purchasing_customers,

    COUNT(o.order_id) AS total_orders,

    ROUND(SUM(o.net_revenue), 2)
        AS total_revenue,

    ROUND(AVG(o.net_revenue), 2)
        AS avg_order_value,

    ROUND(
        COUNT(o.order_id) * 1.0 /
        NULLIF(COUNT(DISTINCT c.customer_id), 0),
        2
    ) AS purchase_frequency

FROM customers c
JOIN orders o
    ON c.customer_id = o.customer_id
WHERE o.order_status = 'Delivered'
GROUP BY c.gender
ORDER BY total_revenue DESC;

WITH customer_first_purchase AS (
    SELECT
        customer_id,
        MIN(order_date) AS first_purchase_date
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
),

customer_events AS (
    SELECT
        DATE_FORMAT(registration_date, '%Y-%m')
            AS month,
        COUNT(*) AS registrations,
        0 AS first_purchases
    FROM customers
    GROUP BY DATE_FORMAT(registration_date, '%Y-%m')

    UNION ALL

    SELECT
        DATE_FORMAT(first_purchase_date, '%Y-%m'),
        0,
        COUNT(*)
    FROM customer_first_purchase
    GROUP BY DATE_FORMAT(first_purchase_date, '%Y-%m')
)

SELECT
    month,
    SUM(registrations) AS new_registrations,
    SUM(first_purchases) AS new_purchasing_customers
FROM customer_events
GROUP BY month
ORDER BY month;

SELECT
    c.customer_id,
    c.customer_name,
    c.city,

    COUNT(o.order_id) AS total_purchases,

    MIN(o.order_date) AS first_purchase_date,

    MAX(o.order_date) AS last_purchase_date,

    DATEDIFF(
        MAX(o.order_date),
        MIN(o.order_date)
    ) AS purchase_span_days,

    ROUND(AVG(o.net_revenue), 2)
        AS avg_order_value,

    ROUND(SUM(o.net_revenue), 2)
        AS historical_customer_value,

    ROUND(SUM(o.contribution_profit), 2)
        AS customer_contribution_profit

FROM customers c
JOIN orders o
    ON c.customer_id = o.customer_id
WHERE o.order_status = 'Delivered'
GROUP BY
    c.customer_id,
    c.customer_name,
    c.city
ORDER BY historical_customer_value DESC;

WITH reference_date AS (
    SELECT
        DATE_ADD(MAX(order_date), INTERVAL 1 DAY)
            AS analysis_date
    FROM orders
),

customer_recency AS (
    SELECT
        customer_id,
        MAX(order_date) AS last_purchase_date
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
),

customer_segments AS (
    SELECT
        c.customer_id,

        CASE
            WHEN cr.last_purchase_date IS NULL
                THEN 'Never Purchased'

            WHEN DATEDIFF(
                r.analysis_date,
                cr.last_purchase_date
            ) <= 30 THEN 'Active'

            WHEN DATEDIFF(
                r.analysis_date,
                cr.last_purchase_date
            ) <= 60 THEN 'At Risk'

            WHEN DATEDIFF(
                r.analysis_date,
                cr.last_purchase_date
            ) <= 90 THEN 'Inactive'

            ELSE 'Dormant'

        END AS customer_status

    FROM customers c
    LEFT JOIN customer_recency cr
        ON c.customer_id = cr.customer_id
    CROSS JOIN reference_date r
)

SELECT
    customer_status,
    COUNT(*) AS total_customers,

    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 2
    ) AS customer_percentage

FROM customer_segments
GROUP BY customer_status
ORDER BY total_customers DESC;