USE flipkart_minutes_db;

CREATE TABLE IF NOT EXISTS customers (
    customer_id VARCHAR(15) PRIMARY KEY,
    customer_name VARCHAR(150) NOT NULL,
    gender VARCHAR(20) NOT NULL,
    age INT NOT NULL,
    city VARCHAR(50) NOT NULL,
	registration_date DATE NOT NULL,
    age_group VARCHAR(20) NOT NULL,
    customer_tenure_days INT NOT NULL,

CHECK (age BETWEEN 1 AND 120),
CHECK (customer_tenure_days >= 0)
);

CREATE TABLE IF NOT EXISTS products (
    product_id VARCHAR(15) PRIMARY KEY,
    product_name VARCHAR(200) NOT NULL,
    category VARCHAR(50) NOT NULL,
    subcategory VARCHAR(100) NOT NULL,
    brand VARCHAR(100) NOT NULL,
    cost_price DECIMAL(12,2) NOT NULL,
    selling_price DECIMAL(12,2) NOT NULL,
    shelf_life_days INT NOT NULL,
    price_outlier_flag TINYINT NOT NULL,
    unit_profit DECIMAL(12,2) NOT NULL,
    profit_margin_percentage DECIMAL(7,2) NOT NULL,
    is_perishable TINYINT NOT NULL,

    CHECK (cost_price > 0),
    CHECK (selling_price >= cost_price),
    CHECK (shelf_life_days >= 0),
    CHECK (price_outlier_flag IN (0,1)),
    CHECK (is_perishable IN (0,1))
);

CREATE TABLE IF NOT EXISTS dark_stores (
    store_id VARCHAR(15) PRIMARY KEY,
    store_name VARCHAR(150) NOT NULL,
    city VARCHAR(50) NOT NULL,
    area VARCHAR(100) NOT NULL,
    opening_date DATE NOT NULL,
    store_capacity INT NOT NULL,
    store_age_days INT NOT NULL,

    CHECK (store_capacity > 0),
    CHECK (store_age_days >= 0)
);

CREATE TABLE IF NOT EXISTS delivery_partners (
    partner_id VARCHAR(15) PRIMARY KEY,
    partner_name VARCHAR(150) NOT NULL,
    store_id VARCHAR(15) NOT NULL,
    joining_date DATE NOT NULL,
    vehicle_type VARCHAR(50) NOT NULL,
    experience_days INT NOT NULL,

    FOREIGN KEY (store_id)
        REFERENCES dark_stores(store_id),

    CHECK (experience_days >= 0)
);

CREATE TABLE IF NOT EXISTS orders (
    order_id VARCHAR(15) PRIMARY KEY,
    customer_id VARCHAR(15) NOT NULL,
    store_id VARCHAR(15) NOT NULL,
    partner_id VARCHAR(15),
    order_datetime DATETIME NOT NULL,
    delivery_datetime DATETIME,
    promised_delivery_minutes INT NOT NULL,
    actual_delivery_minutes INT,
    order_status VARCHAR(20) NOT NULL,
    payment_method VARCHAR(30) NOT NULL,
    order_amount DECIMAL(12,2) NOT NULL,
    discount DECIMAL(12,2) NOT NULL,
    delivery_fee DECIMAL(12,2) NOT NULL,
    delivery_cost DECIMAL(12,2) NOT NULL,
    cancellation_reason VARCHAR(150),

    order_amount_outlier TINYINT NOT NULL,
    delivery_time_outlier TINYINT NOT NULL,
    excessive_delay_flag TINYINT NOT NULL,
    discount_percentage DECIMAL(7,2) NOT NULL,
    high_discount_flag TINYINT NOT NULL,
    total_product_cost DECIMAL(12,2) NOT NULL,
    net_revenue DECIMAL(12,2) NOT NULL,
    contribution_profit DECIMAL(12,2) NOT NULL,
    loss_making_order_flag TINYINT NOT NULL,
    anomaly_count INT NOT NULL,
    combined_anomaly TINYINT NOT NULL,

    order_date DATE NOT NULL,
    order_year INT NOT NULL,
    order_month INT NOT NULL,
    order_month_name VARCHAR(15) NOT NULL,
    order_year_month VARCHAR(7) NOT NULL,
    order_day INT NOT NULL,
    order_day_name VARCHAR(15) NOT NULL,
    order_weekday_number INT NOT NULL,
    order_hour INT NOT NULL,
    order_quarter INT NOT NULL,
    is_weekend TINYINT NOT NULL,
    time_slot VARCHAR(30) NOT NULL,
    peak_hour_flag TINYINT NOT NULL,

    delivery_delay_minutes INT,
    on_time_delivery_flag TINYINT,
    delivery_performance VARCHAR(30) NOT NULL,
    contribution_margin_percentage DECIMAL(12,2),
    gross_profit DECIMAL(12,2) NOT NULL,
    total_items INT NOT NULL,
    total_quantity INT NOT NULL,
    lost_sales_value DECIMAL(12,2) NOT NULL,

    FOREIGN KEY (customer_id)
        REFERENCES customers(customer_id),

    FOREIGN KEY (store_id)
        REFERENCES dark_stores(store_id),

    FOREIGN KEY (partner_id)
        REFERENCES delivery_partners(partner_id),

    CHECK (order_status IN ('Delivered', 'Cancelled')),
    CHECK (order_amount > 0),
    CHECK (discount BETWEEN 0 AND order_amount),
    CHECK (delivery_fee >= 0),
    CHECK (delivery_cost >= 0),
    CHECK (promised_delivery_minutes > 0),
    CHECK (actual_delivery_minutes > 0),
    CHECK (order_hour BETWEEN 0 AND 23),
    CHECK (order_month BETWEEN 1 AND 12),
    CHECK (order_quarter BETWEEN 1 AND 4),
    CHECK (total_quantity >= total_items),
    CHECK (combined_anomaly IN (0,1)),
    CHECK (on_time_delivery_flag IN (0,1)),

    CHECK (
        (
            order_status = 'Delivered'
            AND partner_id IS NOT NULL
            AND delivery_datetime IS NOT NULL
            AND actual_delivery_minutes IS NOT NULL
            AND cancellation_reason IS NULL
        )
        OR
        (
            order_status = 'Cancelled'
            AND partner_id IS NULL
            AND delivery_datetime IS NULL
            AND actual_delivery_minutes IS NULL
            AND cancellation_reason IS NOT NULL
        )
    )
);

CREATE TABLE IF NOT EXISTS order_items (
    order_item_id VARCHAR(20) PRIMARY KEY,
    order_id VARCHAR(15) NOT NULL,
    product_id VARCHAR(15) NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(12,2) NOT NULL,
    unit_cost DECIMAL(12,2) NOT NULL,
    total_price DECIMAL(12,2) NOT NULL,
    total_product_cost DECIMAL(12,2) NOT NULL,
    line_gross_profit_before_discount DECIMAL(12,2) NOT NULL,
    line_margin_percentage DECIMAL(7,2) NOT NULL,

    FOREIGN KEY (order_id)
        REFERENCES orders(order_id),

    FOREIGN KEY (product_id)
        REFERENCES products(product_id),

    UNIQUE (order_id, product_id),

    CHECK (quantity > 0),
    CHECK (unit_price > 0),
    CHECK (unit_cost > 0),
    CHECK (total_price = quantity * unit_price),
    CHECK (total_product_cost = quantity * unit_cost)
);

CREATE TABLE IF NOT EXISTS inventory (
    inventory_id VARCHAR(15) PRIMARY KEY,
    store_id VARCHAR(15) NOT NULL,
    product_id VARCHAR(15) NOT NULL,
    snapshot_date DATE NOT NULL,
    stock_quantity INT NOT NULL,
    reorder_level INT NOT NULL,
    wastage_quantity INT NOT NULL,
    stock_status VARCHAR(30) NOT NULL,

    out_of_stock_flag TINYINT NOT NULL,
    low_stock_flag TINYINT NOT NULL,
    overstock_flag TINYINT NOT NULL,
    wastage_outlier_flag TINYINT NOT NULL,
    unit_cost DECIMAL(12,2) NOT NULL,
    inventory_value DECIMAL(14,2) NOT NULL,
    wastage_cost DECIMAL(12,2) NOT NULL,
    reorder_required_flag TINYINT NOT NULL,
    suggested_reorder_quantity INT NOT NULL,

    FOREIGN KEY (store_id)
        REFERENCES dark_stores(store_id),

    FOREIGN KEY (product_id)
        REFERENCES products(product_id),

    UNIQUE (store_id, product_id, snapshot_date),

    CHECK (stock_quantity >= 0),
    CHECK (reorder_level > 0),
    CHECK (wastage_quantity >= 0),
    CHECK (suggested_reorder_quantity >= 0),
    CHECK (stock_status IN (
        'Healthy Stock',
        'Low Stock',
        'Out of Stock',
        'Overstock'
    ))
);

SHOW TABLES;

SELECT
    TABLE_NAME AS table_name,
    COUNT(*) AS total_columns
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'flipkart_minutes_db'
GROUP BY TABLE_NAME
ORDER BY TABLE_NAME;

SELECT
    CONSTRAINT_TYPE,
    COUNT(*) AS total_constraints
FROM information_schema.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'flipkart_minutes_db'
GROUP BY CONSTRAINT_TYPE;

SHOW TABLES;

SELECT COUNT(*) AS total_columns
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'flipkart_minutes_db';

SELECT
    CONSTRAINT_TYPE,
    COUNT(*) AS total_constraints
FROM information_schema.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'flipkart_minutes_db'
GROUP BY CONSTRAINT_TYPE;

USE flipkart_minutes_db;

SELECT 'customers' AS table_name,
       COUNT(*) AS total_records
FROM customers

UNION ALL

SELECT 'products', COUNT(*)
FROM products

UNION ALL

SELECT 'dark_stores', COUNT(*)
FROM dark_stores

UNION ALL

SELECT 'delivery_partners', COUNT(*)
FROM delivery_partners

UNION ALL

SELECT 'orders', COUNT(*)
FROM orders

UNION ALL

SELECT 'order_items', COUNT(*)
FROM order_items

UNION ALL

SELECT 'inventory', COUNT(*)
FROM inventory;
