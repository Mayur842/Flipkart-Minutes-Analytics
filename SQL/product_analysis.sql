USE flipkart_minutes_db;

SELECT
    p.category,
    COUNT(DISTINCT p.product_id) AS products_sold,
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(i.quantity) AS units_sold,
    ROUND(SUM(i.total_price), 2) AS gross_sales,
    ROUND(SUM(i.total_product_cost), 2) AS product_cost,
    ROUND(
        SUM(i.line_gross_profit_before_discount), 2
    ) AS gross_profit_before_discount
FROM order_items i
JOIN products p
    ON i.product_id = p.product_id
JOIN orders o
    ON i.order_id = o.order_id
WHERE o.order_status = 'Delivered'
GROUP BY p.category
ORDER BY gross_sales DESC;

SELECT
    p.product_id,
    p.product_name,
    p.category,
    SUM(i.quantity) AS units_sold,
    COUNT(DISTINCT i.order_id) AS total_orders,
    ROUND(SUM(i.total_price), 2) AS gross_sales
FROM order_items i
JOIN products p
    ON i.product_id = p.product_id
JOIN orders o
    ON i.order_id = o.order_id
WHERE o.order_status = 'Delivered'
GROUP BY
    p.product_id,
    p.product_name,
    p.category
ORDER BY units_sold DESC, p.product_id
LIMIT 10;

SELECT
    p.product_id,
    p.product_name,
    p.category,
    SUM(i.quantity) AS units_sold,
    ROUND(SUM(i.total_price), 2) AS gross_sales,

    DENSE_RANK() OVER (
        ORDER BY SUM(i.total_price) DESC
    ) AS sales_rank

FROM order_items i
JOIN products p
    ON i.product_id = p.product_id
JOIN orders o
    ON i.order_id = o.order_id
WHERE o.order_status = 'Delivered'
GROUP BY
    p.product_id,
    p.product_name,
    p.category
ORDER BY gross_sales DESC, p.product_id
LIMIT 10;

WITH category_sales AS (
    SELECT
        p.category,
        SUM(i.total_price) AS gross_sales
    FROM order_items i
    JOIN products p
        ON i.product_id = p.product_id
    JOIN orders o
        ON i.order_id = o.order_id
    WHERE o.order_status = 'Delivered'
    GROUP BY p.category
)

SELECT
    category,
    ROUND(gross_sales, 2) AS gross_sales,

    ROUND(
        gross_sales * 100.0 /
        NULLIF(SUM(gross_sales) OVER (), 0),
        2
    ) AS sales_contribution_percentage,

    DENSE_RANK() OVER (
        ORDER BY gross_sales DESC
    ) AS category_rank

FROM category_sales
ORDER BY category_rank;

WITH product_sales AS (
    SELECT
        p.product_id,
        p.product_name,
        p.category,
        SUM(i.quantity) AS units_sold,
        SUM(i.total_price) AS gross_sales
    FROM order_items i
    JOIN products p
        ON i.product_id = p.product_id
    JOIN orders o
        ON i.order_id = o.order_id
    WHERE o.order_status = 'Delivered'
    GROUP BY
        p.product_id,
        p.product_name,
        p.category
),

ranked_products AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY category
            ORDER BY gross_sales DESC, product_id
        ) AS product_rank
    FROM product_sales
)

SELECT
    category,
    product_id,
    product_name,
    units_sold,
    ROUND(gross_sales, 2) AS gross_sales,
    product_rank
FROM ranked_products
WHERE product_rank <= 3
ORDER BY category, product_rank;

WITH category_financials AS (
    SELECT
        p.category,

        SUM(i.total_price) AS gross_sales,

        SUM(
            i.total_price * o.discount /
            NULLIF(o.order_amount, 0)
        ) AS allocated_discount,

        SUM(i.total_product_cost) AS product_cost

    FROM order_items i
    JOIN products p
        ON i.product_id = p.product_id
    JOIN orders o
        ON i.order_id = o.order_id
    WHERE o.order_status = 'Delivered'
    GROUP BY p.category
)

SELECT
    category,
    ROUND(gross_sales, 2) AS gross_sales,
    ROUND(allocated_discount, 2) AS discount,

    ROUND(
        gross_sales - allocated_discount, 2
    ) AS net_product_sales,

    ROUND(product_cost, 2) AS product_cost,

    ROUND(
        gross_sales - allocated_discount - product_cost,
        2
    ) AS gross_profit,

    ROUND(
        (gross_sales - allocated_discount - product_cost)
        * 100.0 /
        NULLIF(gross_sales - allocated_discount, 0),
        2
    ) AS gross_margin_percentage

FROM category_financials
ORDER BY gross_profit DESC;

SELECT
    p.product_id,
    p.product_name,
    p.category,
    p.selling_price
FROM products p
WHERE NOT EXISTS (
    SELECT 1
    FROM order_items i
    JOIN orders o
        ON i.order_id = o.order_id
    WHERE i.product_id = p.product_id
      AND o.order_status = 'Delivered'
)
ORDER BY p.category, p.product_name;

WITH product_sales AS (
    SELECT
        p.product_id,
        p.product_name,
        p.category,
        SUM(i.total_price) AS gross_sales
    FROM order_items i
    JOIN products p
        ON i.product_id = p.product_id
    JOIN orders o
        ON i.order_id = o.order_id
    WHERE o.order_status = 'Delivered'
    GROUP BY
        p.product_id,
        p.product_name,
        p.category
),

cumulative_sales AS (
    SELECT
        *,
        SUM(gross_sales) OVER () AS total_sales,

        SUM(gross_sales) OVER (
            ORDER BY gross_sales DESC, product_id
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS running_sales

    FROM product_sales
)

SELECT
    product_id,
    product_name,
    category,
    ROUND(gross_sales, 2) AS gross_sales,

    ROUND(
        running_sales * 100.0 /
        NULLIF(total_sales, 0), 2
    ) AS cumulative_percentage,

    CASE
        WHEN (running_sales - gross_sales) * 100.0 /
             NULLIF(total_sales, 0) < 80
            THEN 'A'

        WHEN (running_sales - gross_sales) * 100.0 /
             NULLIF(total_sales, 0) < 95
            THEN 'B'

        ELSE 'C'
    END AS abc_class

FROM cumulative_sales
ORDER BY gross_sales DESC, product_id;

USE flipkart_minutes_db;

SELECT
    p.category,
    COUNT(DISTINCT p.product_id) AS products_sold,
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(i.quantity) AS units_sold,
    ROUND(SUM(i.total_price), 2) AS gross_sales,
    ROUND(SUM(i.total_product_cost), 2) AS product_cost,
    ROUND(
        SUM(i.line_gross_profit_before_discount), 2
    ) AS gross_profit_before_discount
FROM order_items i
JOIN products p
    ON i.product_id = p.product_id
JOIN orders o
    ON i.order_id = o.order_id
WHERE o.order_status = 'Delivered'
GROUP BY p.category
ORDER BY gross_sales DESC;

