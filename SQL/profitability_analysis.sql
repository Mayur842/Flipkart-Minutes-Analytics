USE flipkart_minutes_db;

SELECT
    COUNT(*) AS delivered_orders,

    ROUND(SUM(order_amount), 2)
        AS gross_sales,

    ROUND(SUM(discount), 2)
        AS total_discount,

    ROUND(SUM(delivery_fee), 2)
        AS delivery_fee_revenue,

    ROUND(SUM(net_revenue), 2)
        AS total_revenue,

    ROUND(SUM(total_product_cost), 2)
        AS total_cogs,

    ROUND(SUM(gross_profit), 2)
        AS gross_profit,

    ROUND(SUM(delivery_cost), 2)
        AS total_delivery_cost,

    ROUND(SUM(contribution_profit), 2)
        AS contribution_profit,

    ROUND(
        SUM(contribution_profit) * 100.0 /
        NULLIF(SUM(net_revenue), 0), 2
    ) AS contribution_margin,

    ROUND(AVG(contribution_profit), 2)
        AS profit_per_order

FROM orders
WHERE order_status = 'Delivered';

SELECT
    order_year_month,

    COUNT(*) AS delivered_orders,

    ROUND(SUM(net_revenue), 2)
        AS total_revenue,

    ROUND(SUM(total_product_cost), 2)
        AS total_cogs,

    ROUND(SUM(discount), 2)
        AS total_discount,

    ROUND(SUM(delivery_cost), 2)
        AS delivery_cost,

    ROUND(SUM(gross_profit), 2)
        AS gross_profit,

    ROUND(SUM(contribution_profit), 2)
        AS contribution_profit,

    ROUND(
        SUM(contribution_profit) * 100.0 /
        NULLIF(SUM(net_revenue), 0), 2
    ) AS contribution_margin

FROM orders
WHERE order_status = 'Delivered'

GROUP BY order_year_month
ORDER BY order_year_month;

WITH monthly_profit AS (
    SELECT
        order_year_month,

        SUM(contribution_profit)
            AS total_profit

    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY order_year_month
),

profit_comparison AS (
    SELECT
        *,

        LAG(total_profit) OVER (
            ORDER BY order_year_month
        ) AS previous_month_profit

    FROM monthly_profit
)

SELECT
    order_year_month,

    ROUND(total_profit, 2)
        AS current_month_profit,

    ROUND(previous_month_profit, 2)
        AS previous_month_profit,

    ROUND(
        total_profit - previous_month_profit,
        2
    ) AS profit_change,

    ROUND(
        (total_profit - previous_month_profit)
        * 100.0 /
        NULLIF(previous_month_profit, 0),
        2
    ) AS profit_growth_percentage

FROM profit_comparison
ORDER BY order_year_month;

SELECT
    discount_percentage,

    COUNT(*) AS delivered_orders,

    ROUND(SUM(order_amount), 2)
        AS gross_sales,

    ROUND(SUM(discount), 2)
        AS total_discount,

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
        AVG(loss_making_order_flag) * 100, 2
    ) AS loss_making_percentage

FROM orders
WHERE order_status = 'Delivered'

GROUP BY discount_percentage
ORDER BY discount_percentage;

WITH order_profitability AS (
    SELECT
        net_revenue,
        contribution_profit,

        CASE
            WHEN contribution_profit > 0
                THEN 'Profitable'

            WHEN contribution_profit < 0
                THEN 'Loss Making'

            ELSE 'Break Even'

        END AS profitability_status

    FROM orders
    WHERE order_status = 'Delivered'
)

SELECT
    profitability_status,

    COUNT(*) AS total_orders,

    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 2
    ) AS order_percentage,

    ROUND(SUM(net_revenue), 2)
        AS total_revenue,

    ROUND(SUM(contribution_profit), 2)
        AS total_profit_or_loss,

    ROUND(AVG(contribution_profit), 2)
        AS avg_profit_or_loss

FROM order_profitability

GROUP BY profitability_status
ORDER BY total_orders DESC;

SELECT
    o.order_id,
    o.order_date,
    s.city,
    o.order_amount,
    o.discount,
    o.discount_percentage,
    o.delivery_fee,
    o.total_product_cost,
    o.delivery_cost,
    o.net_revenue,
    o.contribution_profit,
    o.contribution_margin_percentage

FROM orders o

JOIN dark_stores s
    ON o.store_id = s.store_id

WHERE o.order_status = 'Delivered'
    AND o.loss_making_order_flag = 1

ORDER BY o.contribution_profit ASC,
         o.order_id

LIMIT 20;

WITH city_profitability AS (
    SELECT
        s.city,

        COUNT(*) AS delivered_orders,

        SUM(o.net_revenue)
            AS total_revenue,

        SUM(o.contribution_profit)
            AS total_profit,

        SUM(o.loss_making_order_flag)
            AS loss_making_orders,

        SUM(o.contribution_profit) * 100.0 /
        NULLIF(SUM(o.net_revenue), 0)
            AS profit_margin

    FROM orders o

    JOIN dark_stores s
        ON o.store_id = s.store_id

    WHERE o.order_status = 'Delivered'
    GROUP BY s.city
)

SELECT
    city,
    delivered_orders,

    ROUND(total_revenue, 2)
        AS total_revenue,

    ROUND(total_profit, 2)
        AS total_profit,

    ROUND(profit_margin, 2)
        AS profit_margin,

    loss_making_orders,

    ROUND(
        loss_making_orders * 100.0 /
        NULLIF(delivered_orders, 0), 2
    ) AS loss_making_percentage,

    DENSE_RANK() OVER (
        ORDER BY total_profit DESC
    ) AS profit_rank,

    DENSE_RANK() OVER (
        ORDER BY profit_margin DESC
    ) AS margin_rank

FROM city_profitability
ORDER BY profit_rank;

WITH order_segments AS (
    SELECT
        net_revenue,
        contribution_profit,
        loss_making_order_flag,

        CASE
            WHEN net_revenue < 200
                THEN 'Below 200'

            WHEN net_revenue < 500
                THEN '200-499'

            WHEN net_revenue < 1000
                THEN '500-999'

            WHEN net_revenue < 2000
                THEN '1000-1999'

            ELSE '2000 and Above'

        END AS order_value_segment

    FROM orders
    WHERE order_status = 'Delivered'
)

SELECT
    order_value_segment,

    COUNT(*) AS total_orders,

    ROUND(AVG(net_revenue), 2)
        AS avg_order_value,

    ROUND(SUM(net_revenue), 2)
        AS total_revenue,

    ROUND(SUM(contribution_profit), 2)
        AS total_profit,

    ROUND(AVG(contribution_profit), 2)
        AS avg_profit_per_order,

    SUM(loss_making_order_flag)
        AS loss_making_orders,

    ROUND(
        AVG(loss_making_order_flag) * 100, 2
    ) AS loss_making_percentage

FROM order_segments
GROUP BY order_value_segment
ORDER BY avg_order_value;

SELECT
    r.customer_segment,

    COUNT(DISTINCT o.customer_id)
        AS total_customers,

    COUNT(o.order_id)
        AS delivered_orders,

    ROUND(SUM(o.net_revenue), 2)
        AS total_revenue,

    ROUND(SUM(o.contribution_profit), 2)
        AS total_profit,

    ROUND(
        SUM(o.contribution_profit) * 100.0 /
        NULLIF(SUM(o.net_revenue), 0), 2
    ) AS contribution_margin,

    ROUND(
        SUM(o.contribution_profit) /
        NULLIF(COUNT(DISTINCT o.customer_id), 0),
        2
    ) AS profit_per_customer

FROM orders o

JOIN vw_customer_rfm r
    ON o.customer_id = r.customer_id

WHERE o.order_status = 'Delivered'

GROUP BY r.customer_segment
ORDER BY total_profit DESC;

WITH discount_scenario AS (
    SELECT
        order_id,
        order_amount,
        discount,
        contribution_profit,

        ROUND(order_amount * 0.10, 2)
            AS proposed_discount

    FROM orders
    WHERE order_status = 'Delivered'
        AND discount_percentage = 15
)

SELECT
    COUNT(*) AS affected_orders,

    ROUND(SUM(discount), 2)
        AS current_discount,

    ROUND(SUM(proposed_discount), 2)
        AS proposed_discount,

    ROUND(
        SUM(discount - proposed_discount), 2
    ) AS discount_savings,

    ROUND(SUM(contribution_profit), 2)
        AS current_profit,

    ROUND(
        SUM(
            contribution_profit +
            discount - proposed_discount
        ), 2
    ) AS simulated_profit,

    ROUND(
        SUM(discount - proposed_discount), 2
    ) AS potential_additional_profit

FROM discount_scenario;

WITH order_financials AS (
    SELECT
        SUM(net_revenue) AS total_revenue,

        SUM(contribution_profit)
            AS contribution_profit

    FROM orders
    WHERE order_status = 'Delivered'
),

inventory_financials AS (
    SELECT
        SUM(wastage_cost)
            AS total_wastage_cost
    FROM inventory
)

SELECT
    ROUND(o.total_revenue, 2)
        AS total_revenue,

    ROUND(o.contribution_profit, 2)
        AS contribution_profit,

    ROUND(i.total_wastage_cost, 2)
        AS recorded_wastage_cost,

    ROUND(
        o.contribution_profit -
        i.total_wastage_cost, 2
    ) AS illustrative_adjusted_profit,

    ROUND(
        (o.contribution_profit -
         i.total_wastage_cost) * 100.0 /
        NULLIF(o.total_revenue, 0), 2
    ) AS illustrative_adjusted_margin

FROM order_financials o
CROSS JOIN inventory_financials i;

SELECT
    COUNT(*) AS delivered_orders,

    ROUND(SUM(net_revenue), 2)
        AS total_revenue,

    ROUND(SUM(total_product_cost), 2)
        AS total_cogs,

    ROUND(SUM(delivery_cost), 2)
        AS delivery_cost,

    ROUND(SUM(contribution_profit), 2)
        AS contribution_profit,

    ROUND(
        SUM(contribution_profit) * 100.0 /
        NULLIF(SUM(net_revenue), 0), 2
    ) AS contribution_margin,

    SUM(loss_making_order_flag)
        AS loss_making_orders,

    SUM(
        CASE
            WHEN ABS(
                net_revenue -
                total_product_cost -
                delivery_cost -
                contribution_profit
            ) > 0.01
            THEN 1
            ELSE 0
        END
    ) AS invalid_profit_records,

    SUM(
        CASE
            WHEN loss_making_order_flag IS NULL
              OR loss_making_order_flag <>
                (contribution_profit < 0)
            THEN 1
            ELSE 0
        END
    ) AS invalid_loss_flags

FROM orders
WHERE order_status = 'Delivered';