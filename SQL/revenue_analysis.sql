USE flipkart_minutes_db;

SELECT
    order_date,
    COUNT(*) AS delivered_orders,
    ROUND(SUM(net_revenue), 2) AS daily_revenue,
    ROUND(SUM(contribution_profit), 2) AS daily_profit,
    ROUND(AVG(net_revenue), 2) AS average_order_value
FROM orders
WHERE order_status = 'Delivered'
GROUP BY order_date
ORDER BY order_date;

SELECT
    order_year_month,
    COUNT(*) AS total_orders,
    SUM(order_status = 'Delivered') AS delivered_orders,
    SUM(order_status = 'Cancelled') AS cancelled_orders,
    ROUND(SUM(net_revenue), 2) AS monthly_revenue,
    ROUND(SUM(contribution_profit), 2) AS monthly_profit,
    ROUND(
        SUM(contribution_profit) * 100.0 /
        NULLIF(SUM(net_revenue), 0), 2
    ) AS profit_margin
FROM orders
GROUP BY order_year_month
ORDER BY order_year_month;

WITH monthly_sales AS (
    SELECT
        order_year_month,
        SUM(net_revenue) AS monthly_revenue
    FROM orders
    GROUP BY order_year_month
),

revenue_comparison AS (
    SELECT
        order_year_month,
        monthly_revenue,
        LAG(monthly_revenue) OVER (
            ORDER BY order_year_month
        ) AS previous_month_revenue
    FROM monthly_sales
)

SELECT
    order_year_month,
    ROUND(monthly_revenue, 2) AS monthly_revenue,
    ROUND(previous_month_revenue, 2)
        AS previous_month_revenue,

    ROUND(
        (monthly_revenue - previous_month_revenue)
        * 100.0 /
        NULLIF(previous_month_revenue, 0), 2
    ) AS mom_growth_percentage

FROM revenue_comparison
ORDER BY order_year_month;

WITH daily_sales AS (
    SELECT
        order_date,
        SUM(net_revenue) AS daily_revenue
    FROM orders
    GROUP BY order_date
)

SELECT
    order_date,
    ROUND(daily_revenue, 2) AS daily_revenue,

    ROUND(
        SUM(daily_revenue) OVER (
            ORDER BY order_date
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ), 2
    ) AS cumulative_revenue

FROM daily_sales
ORDER BY order_date;

WITH RECURSIVE calendar AS (
    SELECT MIN(order_date) AS sales_date
    FROM orders

    UNION ALL

    SELECT sales_date + INTERVAL 1 DAY
    FROM calendar
    WHERE sales_date < (
        SELECT MAX(order_date) FROM orders
    )
),

daily_sales AS (
    SELECT
        c.sales_date AS order_date,
        COALESCE(SUM(o.net_revenue), 0) AS daily_revenue
    FROM calendar c
    LEFT JOIN orders o
        ON c.sales_date = o.order_date
    GROUP BY c.sales_date
)

SELECT
    order_date,
    ROUND(daily_revenue, 2) AS daily_revenue,

    ROUND(
        AVG(daily_revenue) OVER (
            ORDER BY order_date
            ROWS BETWEEN 6 PRECEDING
            AND CURRENT ROW
        ), 2
    ) AS moving_avg_7_days

FROM daily_sales
ORDER BY order_date;

SELECT
    order_date,
    COUNT(*) AS delivered_orders,
    ROUND(SUM(net_revenue), 2) AS total_revenue,
    ROUND(SUM(contribution_profit), 2) AS total_profit,

    DENSE_RANK() OVER (
        ORDER BY SUM(net_revenue) DESC
    ) AS revenue_rank

FROM orders
WHERE order_status = 'Delivered'
GROUP BY order_date
ORDER BY total_revenue DESC, order_date
LIMIT 10;