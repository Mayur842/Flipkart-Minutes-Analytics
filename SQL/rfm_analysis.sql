USE flipkart_minutes_db;

WITH reference_date AS (
    SELECT
        DATE_ADD(MAX(order_date), INTERVAL 1 DAY)
            AS analysis_date
    FROM orders
)

SELECT
    o.customer_id,

    DATEDIFF(
        r.analysis_date,
        MAX(o.order_date)
    ) AS recency,

    COUNT(o.order_id) AS frequency,

    ROUND(SUM(o.net_revenue), 2) AS monetary

FROM orders o
CROSS JOIN reference_date r
WHERE o.order_status = 'Delivered'

GROUP BY
    o.customer_id,
    r.analysis_date

ORDER BY monetary DESC;

CREATE OR REPLACE VIEW vw_customer_rfm AS

WITH reference_date AS (
    SELECT
        DATE_ADD(MAX(order_date), INTERVAL 1 DAY)
            AS analysis_date
    FROM orders
),

rfm_metrics AS (
    SELECT
        o.customer_id,

        DATEDIFF(
            r.analysis_date,
            MAX(o.order_date)
        ) AS recency,

        COUNT(o.order_id) AS frequency,

        ROUND(SUM(o.net_revenue), 2) AS monetary

    FROM orders o
    CROSS JOIN reference_date r
    WHERE o.order_status = 'Delivered'
    GROUP BY
        o.customer_id,
        r.analysis_date
),

rfm_scores AS (
    SELECT
        *,

        CEIL(5 * CUME_DIST() OVER (
            ORDER BY recency DESC
        )) AS r_score,

        CEIL(5 * CUME_DIST() OVER (
            ORDER BY frequency ASC
        )) AS f_score,

        CEIL(5 * CUME_DIST() OVER (
            ORDER BY monetary ASC
        )) AS m_score

    FROM rfm_metrics
)

SELECT
    customer_id,
    recency,
    frequency,
    monetary,
    r_score,
    f_score,
    m_score,

    CONCAT(
        r_score,
        f_score,
        m_score
    ) AS rfm_score,

    r_score + f_score + m_score
        AS total_rfm_score,

    CASE
        WHEN r_score >= 4
         AND f_score >= 4
         AND m_score >= 4
            THEN 'Champions'

        WHEN r_score <= 2
         AND f_score >= 4
         AND m_score >= 4
            THEN 'Cannot Lose Them'

        WHEN r_score >= 3
         AND f_score >= 4
            THEN 'Loyal Customers'

        WHEN r_score >= 4
         AND frequency = 1
            THEN 'New Customers'

        WHEN r_score >= 4
         AND f_score <= 3
            THEN 'Potential Loyalists'

        WHEN r_score <= 2
         AND f_score >= 3
            THEN 'At Risk'

        WHEN r_score = 1
         AND f_score <= 2
            THEN 'Lost Customers'

        WHEN r_score <= 2
         AND f_score <= 2
            THEN 'Hibernating'

        ELSE 'Need Attention'

    END AS customer_segment

FROM rfm_scores;

SELECT * FROM vw_customer_rfm
ORDER BY total_rfm_score DESC, monetary DESC
LIMIT 20;

SELECT
    customer_segment,

    COUNT(*) AS total_customers,

    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 2
    ) AS customer_percentage,

    ROUND(AVG(recency), 2)
        AS avg_recency,

    ROUND(AVG(frequency), 2)
        AS avg_frequency,

    ROUND(AVG(monetary), 2)
        AS avg_customer_value,

    ROUND(SUM(monetary), 2)
        AS total_revenue

FROM vw_customer_rfm
GROUP BY customer_segment
ORDER BY total_revenue DESC;

SELECT
    customer_segment,

    COUNT(*) AS total_customers,

    ROUND(SUM(monetary), 2)
        AS segment_revenue,

    ROUND(
        SUM(monetary) * 100.0 /
        NULLIF(SUM(SUM(monetary)) OVER (), 0),
        2
    ) AS revenue_contribution_percentage,

    DENSE_RANK() OVER (
        ORDER BY SUM(monetary) DESC
    ) AS segment_rank

FROM vw_customer_rfm
GROUP BY customer_segment
ORDER BY segment_rank;

SELECT
    c.city,
    r.customer_segment,

    COUNT(*) AS total_customers,

    ROUND(SUM(r.monetary), 2)
        AS total_revenue,

    ROUND(AVG(r.monetary), 2)
        AS avg_customer_value

FROM vw_customer_rfm r
JOIN customers c
    ON r.customer_id = c.customer_id

GROUP BY
    c.city,
    r.customer_segment

ORDER BY
    c.city,
    total_revenue DESC;
    
SELECT
    c.customer_id,
    c.customer_name,
    c.city,
    r.recency,
    r.frequency,
    r.monetary,
    r.rfm_score,
    r.customer_segment

FROM vw_customer_rfm r
JOIN customers c
    ON r.customer_id = c.customer_id

WHERE r.customer_segment IN (
    'At Risk',
    'Cannot Lose Them'
)

ORDER BY r.monetary DESC
LIMIT 20;

SELECT
    COUNT(*) AS total_customers,

    COUNT(DISTINCT customer_id)
        AS unique_customers,

    SUM(frequency)
        AS total_delivered_orders,

    ROUND(SUM(monetary), 2)
        AS total_revenue,

    MIN(total_rfm_score)
        AS min_rfm_score,

    MAX(total_rfm_score)
        AS max_rfm_score,

    SUM(
        CASE
            WHEN r_score NOT BETWEEN 1 AND 5
              OR f_score NOT BETWEEN 1 AND 5
              OR m_score NOT BETWEEN 1 AND 5
            THEN 1
            ELSE 0
        END
    ) AS invalid_scores,

    SUM(customer_segment IS NULL)
        AS missing_segments

FROM vw_customer_rfm;