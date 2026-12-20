USE flipkart_minutes_db;

SELECT
    COUNT(*) AS inventory_records,

    COUNT(DISTINCT store_id) AS total_stores,

    COUNT(DISTINCT product_id) AS total_products,

    SUM(stock_quantity) AS total_stock_units,

    SUM(wastage_quantity) AS total_wastage_units,

    ROUND(SUM(inventory_value), 2)
        AS total_inventory_value,

    ROUND(SUM(wastage_cost), 2)
        AS total_wastage_cost,

    SUM(out_of_stock_flag) AS out_of_stock_records,

    SUM(low_stock_flag) AS low_stock_records,

    SUM(overstock_flag) AS overstock_records,

    SUM(reorder_required_flag) AS reorder_required,

    ROUND(
        AVG(out_of_stock_flag) * 100, 2
    ) AS stockout_percentage

FROM inventory;

SELECT
    stock_status,

    COUNT(*) AS total_records,

    SUM(stock_quantity) AS stock_units,

    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 2
    ) AS stock_status_percentage,

    ROUND(SUM(inventory_value), 2)
        AS inventory_value

FROM inventory
GROUP BY stock_status
ORDER BY total_records DESC;

SELECT
    p.category,

    COUNT(*) AS inventory_records,

    SUM(i.stock_quantity) AS total_stock,

    ROUND(SUM(i.inventory_value), 2)
        AS inventory_value,

    SUM(i.out_of_stock_flag)
        AS out_of_stock_records,

    SUM(i.low_stock_flag)
        AS low_stock_records,

    SUM(i.overstock_flag)
        AS overstock_records,

    ROUND(
        AVG(i.out_of_stock_flag) * 100, 2
    ) AS stockout_percentage,

    SUM(i.wastage_quantity)
        AS wastage_units,

    ROUND(SUM(i.wastage_cost), 2)
        AS wastage_cost

FROM inventory i
JOIN products p
    ON i.product_id = p.product_id

GROUP BY p.category
ORDER BY inventory_value DESC;

SELECT
    s.city,

    COUNT(DISTINCT s.store_id)
        AS total_stores,

    COUNT(*) AS inventory_records,

    SUM(i.stock_quantity)
        AS total_stock,

    ROUND(SUM(i.inventory_value), 2)
        AS inventory_value,

    SUM(i.out_of_stock_flag)
        AS out_of_stock_records,

    ROUND(
        AVG(i.out_of_stock_flag) * 100, 2
    ) AS stockout_percentage,

    SUM(i.reorder_required_flag)
        AS reorder_required,

    ROUND(SUM(i.wastage_cost), 2)
        AS wastage_cost

FROM inventory i
JOIN dark_stores s
    ON i.store_id = s.store_id

GROUP BY s.city
ORDER BY inventory_value DESC;

SELECT
    p.product_id,
    p.product_name,
    p.category,

    COUNT(DISTINCT i.store_id)
        AS stores_carrying_product,

    SUM(i.out_of_stock_flag)
        AS out_of_stock_stores,

    SUM(i.low_stock_flag)
        AS low_stock_stores,

    SUM(i.stock_quantity)
        AS total_available_stock,

    ROUND(
        AVG(i.out_of_stock_flag) * 100, 2
    ) AS stockout_percentage

FROM inventory i
JOIN products p
    ON i.product_id = p.product_id

GROUP BY
    p.product_id,
    p.product_name,
    p.category

HAVING SUM(i.out_of_stock_flag) > 0

ORDER BY
    out_of_stock_stores DESC,
    stockout_percentage DESC,
    p.product_id

LIMIT 20;

WITH category_wastage AS (
    SELECT
        p.category,

        SUM(i.wastage_quantity)
            AS wastage_units,

        SUM(i.wastage_cost)
            AS wastage_cost

    FROM inventory i
    JOIN products p
        ON i.product_id = p.product_id

    GROUP BY p.category
)

SELECT
    category,

    wastage_units,

    ROUND(wastage_cost, 2)
        AS total_wastage_cost,

    ROUND(
        wastage_cost * 100.0 /
        NULLIF(SUM(wastage_cost) OVER (), 0),
        2
    ) AS wastage_cost_contribution,

    DENSE_RANK() OVER (
        ORDER BY wastage_cost DESC
    ) AS wastage_rank

FROM category_wastage
ORDER BY wastage_rank;

SELECT
    CASE
        WHEN p.is_perishable = 1
            THEN 'Perishable'
        ELSE 'Non-Perishable'
    END AS product_type,

    COUNT(*) AS inventory_records,

    SUM(i.stock_quantity)
        AS total_stock,

    SUM(i.wastage_quantity)
        AS total_wastage,

    ROUND(SUM(i.inventory_value), 2)
        AS inventory_value,

    ROUND(SUM(i.wastage_cost), 2)
        AS wastage_cost,

    ROUND(
        SUM(i.wastage_quantity) * 100.0 /
        NULLIF(
            SUM(i.stock_quantity) +
            SUM(i.wastage_quantity), 0
        ), 2
    ) AS snapshot_wastage_ratio

FROM inventory i
JOIN products p
    ON i.product_id = p.product_id

GROUP BY product_type
ORDER BY wastage_cost DESC;

SELECT
    i.inventory_id,
    s.store_name,
    s.city,
    p.product_id,
    p.product_name,
    p.category,

    i.stock_quantity,
    i.reorder_level,
    i.suggested_reorder_quantity,

    ROUND(
        i.suggested_reorder_quantity *
        i.unit_cost, 2
    ) AS estimated_reorder_cost,

    CASE
        WHEN i.stock_quantity = 0
            THEN 'Critical'

        WHEN i.stock_quantity <=
            i.reorder_level * 0.5
            THEN 'High'

        ELSE 'Medium'

    END AS reorder_priority

FROM inventory i

JOIN products p
    ON i.product_id = p.product_id

JOIN dark_stores s
    ON i.store_id = s.store_id

WHERE i.reorder_required_flag = 1

ORDER BY
    CASE reorder_priority
        WHEN 'Critical' THEN 1
        WHEN 'High' THEN 2
        ELSE 3
    END,

    estimated_reorder_cost DESC;
    
    SELECT
    s.city,

    COUNT(*) AS reorder_records,

    SUM(i.suggested_reorder_quantity)
        AS total_reorder_units,

    ROUND(
        SUM(
            i.suggested_reorder_quantity *
            i.unit_cost
        ), 2
    ) AS estimated_reorder_budget

FROM inventory i

JOIN dark_stores s
    ON i.store_id = s.store_id

WHERE i.reorder_required_flag = 1

GROUP BY s.city
ORDER BY estimated_reorder_budget DESC;

SELECT
    p.category,

    COUNT(*) AS overstock_records,

    SUM(i.stock_quantity)
        AS overstock_product_units,

    ROUND(SUM(i.inventory_value), 2)
        AS capital_in_overstock_records,

    ROUND(AVG(i.stock_quantity), 2)
        AS avg_stock_quantity

FROM inventory i

JOIN products p
    ON i.product_id = p.product_id

WHERE i.overstock_flag = 1

GROUP BY p.category
ORDER BY capital_in_overstock_records DESC;


WITH store_risk AS (
    SELECT
        s.store_id,
        s.store_name,
        s.city,

        COUNT(*) AS inventory_records,

        SUM(i.out_of_stock_flag)
            AS out_of_stock_records,

        SUM(i.low_stock_flag)
            AS low_stock_records,

        SUM(i.overstock_flag)
            AS overstock_records,

        SUM(i.wastage_outlier_flag)
            AS wastage_anomalies,

        SUM(
            CASE
                WHEN i.out_of_stock_flag = 1
                  OR i.low_stock_flag = 1
                  OR i.overstock_flag = 1
                  OR i.wastage_outlier_flag = 1
                THEN 1
                ELSE 0
            END
        ) AS risky_inventory_records

    FROM inventory i

    JOIN dark_stores s
        ON i.store_id = s.store_id

    GROUP BY
        s.store_id,
        s.store_name,
        s.city
)

SELECT
    *,

    ROUND(
        risky_inventory_records * 100.0 /
        NULLIF(inventory_records, 0), 2
    ) AS inventory_risk_percentage,

    DENSE_RANK() OVER (
        ORDER BY
            risky_inventory_records * 1.0 /
            NULLIF(inventory_records, 0) DESC
    ) AS risk_rank

FROM store_risk
ORDER BY risk_rank, store_id;

SELECT
    COUNT(*) AS total_inventory_records,

    SUM(stock_quantity)
        AS total_stock_units,

    SUM(wastage_quantity)
        AS total_wastage_units,

    ROUND(SUM(inventory_value), 2)
        AS total_inventory_value,

    ROUND(SUM(wastage_cost), 2)
        AS total_wastage_cost,

    SUM(out_of_stock_flag)
        AS out_of_stock_records,

    SUM(low_stock_flag)
        AS low_stock_records,

    SUM(overstock_flag)
        AS overstock_records,

    SUM(wastage_outlier_flag)
        AS wastage_anomalies,

    SUM(
        CASE
            WHEN stock_quantity < 0
              OR wastage_quantity < 0
            THEN 1
            ELSE 0
        END
    ) AS invalid_stock_records,

    SUM(
        CASE
            WHEN ABS(
                inventory_value -
                stock_quantity * unit_cost
            ) > 0.01
            THEN 1
            ELSE 0
        END
    ) AS invalid_inventory_values,

    SUM(
        CASE
            WHEN ABS(
                wastage_cost -
                wastage_quantity * unit_cost
            ) > 0.01
            THEN 1
            ELSE 0
        END
    ) AS invalid_wastage_costs

FROM inventory;