USE flipkart_minutes_db;

SELECT
    customer_id,
    MIN(order_date) AS first_purchase_date,

    DATE_FORMAT(
        MIN(order_date), '%Y-%m'
    ) AS cohort_month

FROM orders
WHERE order_status = 'Delivered'
GROUP BY customer_id
ORDER BY first_purchase_date;

WITH first_purchase AS (
    SELECT
        customer_id,
        MIN(order_date) AS first_purchase_date
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
)

SELECT
    DATE_FORMAT(
        first_purchase_date, '%Y-%m'
    ) AS cohort_month,

    COUNT(*) AS cohort_size

FROM first_purchase
GROUP BY cohort_month
ORDER BY cohort_month;

CREATE OR REPLACE VIEW vw_customer_cohort_activity AS

WITH first_purchase AS (
    SELECT
        customer_id,
        MIN(order_date) AS first_purchase_date
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
)

SELECT DISTINCT
    o.customer_id,

    CAST(
        DATE_FORMAT(
            f.first_purchase_date, '%Y-%m-01'
        ) AS DATE
    ) AS cohort_month,

    CAST(
        DATE_FORMAT(
            o.order_date, '%Y-%m-01'
        ) AS DATE
    ) AS activity_month,

    PERIOD_DIFF(
        EXTRACT(YEAR_MONTH FROM o.order_date),
        EXTRACT(
            YEAR_MONTH FROM f.first_purchase_date
        )
    ) AS month_number

FROM orders o
JOIN first_purchase f
    ON o.customer_id = f.customer_id

WHERE o.order_status = 'Delivered';

CREATE OR REPLACE VIEW vw_cohort_retention AS

WITH RECURSIVE month_offsets AS (
    SELECT 0 AS month_number

    UNION ALL

    SELECT month_number + 1
    FROM month_offsets
    WHERE month_number < 24
),

cohort_sizes AS (
    SELECT
        cohort_month,
        COUNT(DISTINCT customer_id) AS cohort_size
    FROM vw_customer_cohort_activity
    WHERE month_number = 0
    GROUP BY cohort_month
),

monthly_activity AS (
    SELECT
        cohort_month,
        month_number,
        COUNT(DISTINCT customer_id)
            AS active_customers
    FROM vw_customer_cohort_activity
    GROUP BY cohort_month, month_number
),

reference_date AS (
    SELECT
        MAX(order_date) AS analysis_date
    FROM orders
)

SELECT
    c.cohort_month,
    m.month_number,
    c.cohort_size,

    COALESCE(a.active_customers, 0)
        AS active_customers,

    ROUND(
        COALESCE(a.active_customers, 0)
        * 100.0 /
        NULLIF(c.cohort_size, 0), 2
    ) AS retention_rate,

    CASE
        WHEN LAST_DAY(
            DATE_ADD(
                c.cohort_month,
                INTERVAL m.month_number MONTH
            )
        ) > r.analysis_date
        THEN 1
        ELSE 0
    END AS partial_month_flag

FROM cohort_sizes c
CROSS JOIN month_offsets m
CROSS JOIN reference_date r

LEFT JOIN monthly_activity a
    ON c.cohort_month = a.cohort_month
    AND m.month_number = a.month_number

WHERE DATE_ADD(
    c.cohort_month,
    INTERVAL m.month_number MONTH
) <= r.analysis_date;

SELECT
    cohort_month,
    month_number,
    cohort_size,
    active_customers,
    retention_rate,
    partial_month_flag
FROM vw_cohort_retention
ORDER BY cohort_month, month_number;

SELECT
    cohort_month,
    MAX(cohort_size) AS cohort_size,

    MAX(CASE WHEN month_number = 0
        THEN retention_rate END) AS M0,

    MAX(CASE WHEN month_number = 1
        THEN retention_rate END) AS M1,

    MAX(CASE WHEN month_number = 2
        THEN retention_rate END) AS M2,

    MAX(CASE WHEN month_number = 3
        THEN retention_rate END) AS M3,

    MAX(CASE WHEN month_number = 4
        THEN retention_rate END) AS M4,

    MAX(CASE WHEN month_number = 5
        THEN retention_rate END) AS M5,

    MAX(CASE WHEN month_number = 6
        THEN retention_rate END) AS M6,

    MAX(CASE WHEN month_number = 7
        THEN retention_rate END) AS M7,

    MAX(CASE WHEN month_number = 8
        THEN retention_rate END) AS M8,

    MAX(CASE WHEN month_number = 9
        THEN retention_rate END) AS M9,

    MAX(CASE WHEN month_number = 10
        THEN retention_rate END) AS M10,

    MAX(CASE WHEN month_number = 11
        THEN retention_rate END) AS M11,

    MAX(CASE WHEN month_number = 12
        THEN retention_rate END) AS M12

FROM vw_cohort_retention
GROUP BY cohort_month
ORDER BY cohort_month;

SELECT
    month_number,

    COUNT(*) AS eligible_cohorts,

    SUM(cohort_size) AS eligible_customers,

    SUM(active_customers) AS retained_customers,

    ROUND(
        SUM(active_customers) * 100.0 /
        NULLIF(SUM(cohort_size), 0), 2
    ) AS weighted_retention_rate

FROM vw_cohort_retention

WHERE partial_month_flag = 0

GROUP BY month_number
ORDER BY month_number;

WITH first_purchase AS (
    SELECT
        customer_id,
        MIN(order_date) AS first_purchase_date
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
)

SELECT
    DATE_FORMAT(
        f.first_purchase_date, '%Y-%m'
    ) AS cohort_month,

    COUNT(DISTINCT o.customer_id)
        AS total_customers,

    COUNT(o.order_id)
        AS total_orders,

    ROUND(SUM(o.net_revenue), 2)
        AS cohort_revenue,

    ROUND(SUM(o.contribution_profit), 2)
        AS contribution_profit,

    ROUND(
        SUM(o.net_revenue) /
        NULLIF(COUNT(DISTINCT o.customer_id), 0),
        2
    ) AS revenue_per_customer

FROM orders o
JOIN first_purchase f
    ON o.customer_id = f.customer_id

WHERE o.order_status = 'Delivered'

GROUP BY cohort_month
ORDER BY cohort_month;

SELECT
    COUNT(*) AS total_cohorts,

    SUM(cohort_size) AS total_customers,

    SUM(active_customers) AS month_zero_customers,

    SUM(
        CASE
            WHEN retention_rate <> 100
            THEN 1
            ELSE 0
        END
    ) AS invalid_month_zero_records,

    (
        SELECT COUNT(*)
        FROM vw_cohort_retention
        WHERE retention_rate NOT BETWEEN 0 AND 100
    ) AS invalid_retention_records

FROM vw_cohort_retention
WHERE month_number = 0;

SELECT COUNT(*) AS total_rows
FROM (
    SELECT
        customer_id,
        MIN(order_date) AS first_purchase_date
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
) AS first_purchase;