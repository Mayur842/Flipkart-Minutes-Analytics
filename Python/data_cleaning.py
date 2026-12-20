import pandas as pd
from pathlib import Path

base_path = Path(__file__).resolve().parents[1]

raw_path = base_path / "data" / "raw"
processed_path = base_path / "data" / "processed"
reports_path = base_path / "reports"

processed_path.mkdir(parents=True, exist_ok=True)
reports_path.mkdir(parents=True, exist_ok=True)

datasets = {
    "customers": pd.read_csv(
        raw_path / "customers.csv"
    ),
    "products": pd.read_csv(
        raw_path / "products.csv"
    ),
    "dark_stores": pd.read_csv(
        raw_path / "dark_stores.csv"
    ),
    "delivery_partners": pd.read_csv(
        raw_path / "delivery_partners.csv"
    ),
    "orders": pd.read_csv(
        raw_path / "orders.csv"
    ),
    "order_items": pd.read_csv(
        raw_path / "order_items.csv"
    ),
    "inventory": pd.read_csv(
        raw_path / "inventory.csv"
    )
}

summary = []
column_profile = []

for name, df in datasets.items():

    print("\n" + "=" * 60)
    print("DATASET:", name.upper())
    print("=" * 60)

    print("Total Rows:", len(df))
    print("Total Columns:", len(df.columns))

    print("\nData Types:")
    print(df.dtypes)

    print("\nMissing Values:")
    print(df.isnull().sum())

    print("\nDuplicate Rows:")
    print(df.duplicated().sum())

    print("\nUnique Values:")
    print(df.nunique())

    memory_mb = (
        df.memory_usage(deep=True).sum()
        / (1024 ** 2)
    )

    print("\nMemory Usage:")
    print(round(memory_mb, 2), "MB")

    summary.append({
        "dataset_name": name,
        "total_rows": len(df),
        "total_columns": len(df.columns),
        "missing_values": df.isnull().sum().sum(),
        "duplicate_rows": df.duplicated().sum(),
        "memory_mb": round(memory_mb, 2)
    })

    for column in df.columns:

        missing_count = df[column].isnull().sum()

        missing_percentage = (
            missing_count / len(df) * 100
            if len(df) > 0 else 0
        )

        column_profile.append({
            "dataset_name": name,
            "column_name": column,
            "data_type": str(df[column].dtype),
            "missing_count": missing_count,
            "missing_percentage": round(
                missing_percentage, 2
            ),
            "unique_values": df[column].nunique()
        })

summary_df = pd.DataFrame(summary)

profile_df = pd.DataFrame(column_profile)

summary_df.to_csv(
    reports_path / "data_quality_summary.csv",
    index=False
)

profile_df.to_csv(
    reports_path / "column_profile.csv",
    index=False
)

print("\n" + "=" * 60)
print("OVERALL DATA QUALITY SUMMARY")
print("=" * 60)

print(summary_df.to_string(index=False))

print("\nTotal Records:", summary_df["total_rows"].sum())

print("\nData Profiling Completed Successfully!")

print("Reports saved in reports folder.")

# ==================================================
# STEP 5.7 - DATA QUALITY VALIDATION
# ==================================================

print("\n" + "=" * 60)
print("DATA QUALITY VALIDATION")
print("=" * 60)

validation_results = []


def add_result(dataset, check, invalid_count):

    status = "PASS" if invalid_count == 0 else "FAIL"

    validation_results.append({
        "dataset": dataset,
        "validation_check": check,
        "invalid_records": int(invalid_count),
        "status": status
    })

    print(
        f"{dataset} | {check} | "
        f"Invalid: {invalid_count} | {status}"
    )


# --------------------------------------------------
# 1. MISSING VALUES VALIDATION
# --------------------------------------------------

print("\n--- MISSING VALUES VALIDATION ---")

orders = datasets["orders"]

for name, df in datasets.items():

    if name != "orders":

        add_result(
            name,
            "Unexpected Missing Values",
            df.isnull().sum().sum()
        )

delivered = orders["order_status"] == "Delivered"
cancelled = orders["order_status"] == "Cancelled"

delivery_columns = [
    "partner_id",
    "delivery_datetime",
    "actual_delivery_minutes"
]

for column in delivery_columns:

    add_result(
        "orders",
        f"Delivered - Missing {column}",
        orders.loc[delivered, column].isnull().sum()
    )

    add_result(
        "orders",
        f"Cancelled - Unexpected {column}",
        orders.loc[cancelled, column].notna().sum()
    )

add_result(
    "orders",
    "Delivered - Unexpected Cancellation Reason",
    orders.loc[
        delivered, "cancellation_reason"
    ].notna().sum()
)

add_result(
    "orders",
    "Cancelled - Missing Cancellation Reason",
    orders.loc[
        cancelled, "cancellation_reason"
    ].isnull().sum()
)

required_columns = [
    column for column in orders.columns
    if column not in delivery_columns
    + ["cancellation_reason"]
]

add_result(
    "orders",
    "Required Columns Missing Values",
    orders[required_columns].isnull().sum().sum()
)

add_result(
    "orders",
    "Invalid Order Status",
    (~orders["order_status"].isin(
        ["Delivered", "Cancelled"]
    )).sum()
)


# --------------------------------------------------
# 2. PRIMARY KEY VALIDATION
# --------------------------------------------------

print("\n--- PRIMARY KEY VALIDATION ---")

primary_keys = {
    "customers": "customer_id",
    "products": "product_id",
    "dark_stores": "store_id",
    "delivery_partners": "partner_id",
    "orders": "order_id",
    "order_items": "order_item_id",
    "inventory": "inventory_id"
}

for name, primary_key in primary_keys.items():

    df = datasets[name]

    add_result(
        name,
        f"Duplicate {primary_key}",
        df[primary_key].duplicated().sum()
    )

    add_result(
        name,
        f"Missing {primary_key}",
        df[primary_key].isnull().sum()
    )


# --------------------------------------------------
# 3. FOREIGN KEY VALIDATION
# --------------------------------------------------

print("\n--- FOREIGN KEY VALIDATION ---")

relationships = [

    ("delivery_partners", "store_id",
     "dark_stores", "store_id"),

    ("orders", "customer_id",
     "customers", "customer_id"),

    ("orders", "store_id",
     "dark_stores", "store_id"),

    ("orders", "partner_id",
     "delivery_partners", "partner_id"),

    ("order_items", "order_id",
     "orders", "order_id"),

    ("order_items", "product_id",
     "products", "product_id"),

    ("inventory", "store_id",
     "dark_stores", "store_id"),

    ("inventory", "product_id",
     "products", "product_id")
]

for child, foreign_key, parent, primary_key in relationships:

    child_df = datasets[child]
    parent_df = datasets[parent]

    values = child_df[foreign_key].dropna()

    invalid_count = (
        ~values.isin(parent_df[primary_key])
    ).sum()

    add_result(
        child,
        f"{foreign_key} -> {parent}",
        invalid_count
    )


# --------------------------------------------------
# 4. BUSINESS RELATIONSHIP VALIDATION
# --------------------------------------------------

print("\n--- BUSINESS RELATIONSHIP VALIDATION ---")

customers = datasets["customers"]
stores = datasets["dark_stores"]
partners = datasets["delivery_partners"]

customer_city = customers.set_index(
    "customer_id"
)["city"]

store_city = stores.set_index(
    "store_id"
)["city"]

order_customer_city = orders["customer_id"].map(
    customer_city
)

order_store_city = orders["store_id"].map(
    store_city
)

add_result(
    "orders",
    "Customer and Store City Mismatch",
    (order_customer_city != order_store_city).sum()
)

partner_store = partners.set_index(
    "partner_id"
)["store_id"]

delivered_orders = orders.loc[delivered]

assigned_store = delivered_orders["partner_id"].map(
    partner_store
)

add_result(
    "orders",
    "Partner and Order Store Mismatch",
    (assigned_store != delivered_orders["store_id"]).sum()
)


# --------------------------------------------------
# 5. SAVE VALIDATION REPORT
# --------------------------------------------------

validation_df = pd.DataFrame(validation_results)

validation_df.to_csv(
    reports_path / "data_validation_report.csv",
    index=False
)

passed = (validation_df["status"] == "PASS").sum()
failed = (validation_df["status"] == "FAIL").sum()

print("\n" + "=" * 60)
print("FINAL VALIDATION SUMMARY")
print("=" * 60)

print("Total Validation Checks:", len(validation_df))
print("Passed Checks:", passed)
print("Failed Checks:", failed)

print(
    "Validation Pass Rate:",
    round(passed / len(validation_df) * 100, 2),
    "%"
)

if failed == 0:

    print("\nAll Validation Checks Passed!")

else:

    print("\nData Quality Issues Detected!")

    print(
        validation_df[
            validation_df["status"] == "FAIL"
        ].to_string(index=False)
    )

print("\nValidation Report Saved Successfully!")

# ==================================================
# STEP 5.8 - DATE AND FINANCIAL VALIDATION
# ==================================================

import numpy as np

print("\n" + "=" * 60)
print("DATE AND FINANCIAL VALIDATION")
print("=" * 60)

customers = datasets["customers"]
products = datasets["products"]
stores = datasets["dark_stores"]
partners = datasets["delivery_partners"]
orders = datasets["orders"]
items = datasets["order_items"]
inventory = datasets["inventory"]

# --------------------------------------------------
# 1. DATA TYPE CONVERSION
# --------------------------------------------------

print("\n--- DATA TYPE CONVERSION ---")

date_columns = {
    "customers": ["registration_date"],
    "dark_stores": ["opening_date"],
    "delivery_partners": ["joining_date"],
    "orders": [
        "order_datetime",
        "delivery_datetime"
    ],
    "inventory": ["snapshot_date"]
}

for name, columns in date_columns.items():

    df = datasets[name]

    for column in columns:

        original_values = df[column].copy()

        df[column] = pd.to_datetime(
            df[column],
            errors="coerce"
        )

        invalid_dates = (
            original_values.notna()
            & df[column].isna()
        ).sum()

        add_result(
            name,
            f"Invalid Date Format - {column}",
            invalid_dates
        )


# --------------------------------------------------
# 2. DATE VALIDATION
# --------------------------------------------------

print("\n--- DATE VALIDATION ---")

now = pd.Timestamp.now()

for name, columns in date_columns.items():

    df = datasets[name]

    for column in columns:

        add_result(
            name,
            f"Future Date - {column}",
            (df[column] > now).sum()
        )

registration_dates = customers.set_index(
    "customer_id"
)["registration_date"]

opening_dates = stores.set_index(
    "store_id"
)["opening_date"]

joining_dates = partners.set_index(
    "partner_id"
)["joining_date"]

order_registration = orders["customer_id"].map(
    registration_dates
)

order_store_opening = orders["store_id"].map(
    opening_dates
)

order_partner_joining = orders["partner_id"].map(
    joining_dates
)

add_result(
    "orders",
    "Order Before Customer Registration",
    (orders["order_datetime"] < order_registration).sum()
)

add_result(
    "orders",
    "Order Before Store Opening",
    (orders["order_datetime"] < order_store_opening).sum()
)

add_result(
    "orders",
    "Order Before Partner Joining",
    (orders["order_datetime"] < order_partner_joining).sum()
)

partner_store_opening = partners["store_id"].map(
    opening_dates
)

add_result(
    "delivery_partners",
    "Partner Joined Before Store Opening",
    (
        partners["joining_date"]
        < partner_store_opening
    ).sum()
)

inventory_store_opening = inventory["store_id"].map(
    opening_dates
)

add_result(
    "inventory",
    "Inventory Before Store Opening",
    (
        inventory["snapshot_date"]
        < inventory_store_opening
    ).sum()
)


# --------------------------------------------------
# 3. DELIVERY TIME VALIDATION
# --------------------------------------------------

print("\n--- DELIVERY TIME VALIDATION ---")

delivered_orders = orders[
    orders["order_status"] == "Delivered"
].copy()

add_result(
    "orders",
    "Delivery Before Order Time",
    (
        delivered_orders["delivery_datetime"]
        < delivered_orders["order_datetime"]
    ).sum()
)

calculated_minutes = (
    delivered_orders["delivery_datetime"]
    - delivered_orders["order_datetime"]
).dt.total_seconds() / 60

add_result(
    "orders",
    "Delivery Duration Mismatch",
    (
        ~np.isclose(
            calculated_minutes,
            delivered_orders["actual_delivery_minutes"],
            atol=0.01,
            rtol=0
        )
    ).sum()
)

add_result(
    "orders",
    "Non-Positive Delivery Duration",
    (
        delivered_orders["actual_delivery_minutes"] <= 0
    ).sum()
)

add_result(
    "orders",
    "Invalid Promised Delivery Time",
    (orders["promised_delivery_minutes"] <= 0).sum()
)


# --------------------------------------------------
# 4. PRODUCT PRICE VALIDATION
# --------------------------------------------------

print("\n--- PRODUCT PRICE VALIDATION ---")

add_result(
    "products",
    "Non-Positive Selling Price",
    (products["selling_price"] <= 0).sum()
)

add_result(
    "products",
    "Non-Positive Cost Price",
    (products["cost_price"] <= 0).sum()
)

add_result(
    "products",
    "Cost Price Above Selling Price",
    (
        products["cost_price"]
        > products["selling_price"]
    ).sum()
)


# --------------------------------------------------
# 5. ORDER ITEMS VALIDATION
# --------------------------------------------------

print("\n--- ORDER ITEMS VALIDATION ---")

add_result(
    "order_items",
    "Invalid Quantity",
    (items["quantity"] <= 0).sum()
)

calculated_item_total = (
    items["quantity"] * items["unit_price"]
).round(2)

add_result(
    "order_items",
    "Item Total Price Mismatch",
    (
        ~np.isclose(
            calculated_item_total,
            items["total_price"],
            atol=0.01,
            rtol=0
        )
    ).sum()
)

product_selling_prices = products.set_index(
    "product_id"
)["selling_price"]

product_cost_prices = products.set_index(
    "product_id"
)["cost_price"]

expected_unit_price = items["product_id"].map(
    product_selling_prices
)

expected_unit_cost = items["product_id"].map(
    product_cost_prices
)

add_result(
    "order_items",
    "Unit Selling Price Mismatch",
    (
        ~np.isclose(
            items["unit_price"],
            expected_unit_price,
            atol=0.01,
            rtol=0
        )
    ).sum()
)

add_result(
    "order_items",
    "Unit Cost Price Mismatch",
    (
        ~np.isclose(
            items["unit_cost"],
            expected_unit_cost,
            atol=0.01,
            rtol=0
        )
    ).sum()
)

add_result(
    "order_items",
    "Duplicate Products Within Order",
    items.duplicated(
        subset=["order_id", "product_id"]
    ).sum()
)


# --------------------------------------------------
# 6. ORDER FINANCIAL VALIDATION
# --------------------------------------------------

print("\n--- ORDER FINANCIAL VALIDATION ---")

calculated_order_amounts = items.groupby(
    "order_id"
)["total_price"].sum()

expected_order_amount = orders["order_id"].map(
    calculated_order_amounts
)

add_result(
    "orders",
    "Order Amount Mismatch",
    (
        ~np.isclose(
            orders["order_amount"],
            expected_order_amount,
            atol=0.01,
            rtol=0
        )
    ).sum()
)

add_result(
    "orders",
    "Non-Positive Order Amount",
    (orders["order_amount"] <= 0).sum()
)

add_result(
    "orders",
    "Negative Discount",
    (orders["discount"] < 0).sum()
)

add_result(
    "orders",
    "Discount Above Order Amount",
    (
        orders["discount"]
        > orders["order_amount"]
    ).sum()
)

add_result(
    "orders",
    "Discount Above 15 Percent",
    (
        orders["discount"]
        > orders["order_amount"] * 0.15 + 0.01
    ).sum()
)

add_result(
    "orders",
    "Negative Delivery Fee",
    (orders["delivery_fee"] < 0).sum()
)

add_result(
    "orders",
    "Negative Delivery Cost",
    (orders["delivery_cost"] < 0).sum()
)

cancelled_orders = orders[
    orders["order_status"] == "Cancelled"
]

add_result(
    "orders",
    "Cancelled Order With Delivery Fee",
    (cancelled_orders["delivery_fee"] != 0).sum()
)

add_result(
    "orders",
    "Cancelled Order With Delivery Cost",
    (cancelled_orders["delivery_cost"] != 0).sum()
)


# --------------------------------------------------
# 7. SAVE UPDATED VALIDATION REPORT
# --------------------------------------------------

validation_df = pd.DataFrame(validation_results)

validation_df.to_csv(
    reports_path / "data_validation_report.csv",
    index=False
)

passed = (
    validation_df["status"] == "PASS"
).sum()

failed = (
    validation_df["status"] == "FAIL"
).sum()

print("\n" + "=" * 60)
print("UPDATED FINAL VALIDATION SUMMARY")
print("=" * 60)

print("Total Validation Checks:", len(validation_df))
print("Passed Checks:", passed)
print("Failed Checks:", failed)

print(
    "Validation Pass Rate:",
    round(passed / len(validation_df) * 100, 2),
    "%"
)

if failed == 0:

    print("\nAll Validation Checks Passed!")

else:

    print("\nData Quality Issues Detected!")

    print(
        validation_df[
            validation_df["status"] == "FAIL"
        ].to_string(index=False)
    )

print("\nUpdated Validation Report Saved Successfully!")

# ==================================================
# STEP 5.9 - OUTLIER AND ANOMALY DETECTION
# ==================================================

print("\n" + "=" * 60)
print("OUTLIER AND ANOMALY DETECTION")
print("=" * 60)

anomaly_summary = []


# --------------------------------------------------
# 1. IQR FUNCTION
# --------------------------------------------------

def detect_outliers(series):

    q1 = series.quantile(0.25)
    q3 = series.quantile(0.75)

    iqr = q3 - q1

    lower_bound = q1 - 1.5 * iqr
    upper_bound = q3 + 1.5 * iqr

    outliers = (
        (series < lower_bound)
        | (series > upper_bound)
    )

    return outliers, lower_bound, upper_bound


def add_anomaly(name, flag, eligible=None):

    if eligible is None:
        eligible = pd.Series(True, index=flag.index)

    total = int(eligible.sum())
    count = int((flag & eligible).sum())

    percentage = (
        count / total * 100
        if total > 0 else 0
    )

    anomaly_summary.append({
        "anomaly_type": name,
        "total_records": total,
        "anomaly_count": count,
        "anomaly_percentage": round(percentage, 2)
    })

    print(
        f"{name}: {count} "
        f"({percentage:.2f}%)"
    )


# --------------------------------------------------
# 2. ORDER AMOUNT OUTLIERS
# --------------------------------------------------

print("\n--- ORDER AMOUNT OUTLIERS ---")

amount_flag, lower, upper = detect_outliers(
    orders["order_amount"]
)

orders["order_amount_outlier"] = amount_flag.astype(int)

print("Lower Bound:", round(lower, 2))
print("Upper Bound:", round(upper, 2))

add_anomaly(
    "Order Amount Outlier",
    amount_flag
)


# --------------------------------------------------
# 3. DELIVERY TIME OUTLIERS
# --------------------------------------------------

print("\n--- DELIVERY TIME OUTLIERS ---")

delivered_mask = orders["order_status"] == "Delivered"

delivery_flag, lower, upper = detect_outliers(
    orders.loc[
        delivered_mask,
        "actual_delivery_minutes"
    ]
)

orders["delivery_time_outlier"] = 0

orders.loc[
    delivered_mask,
    "delivery_time_outlier"
] = delivery_flag.astype(int)

print("Lower Bound:", round(lower, 2))
print("Upper Bound:", round(upper, 2))

add_anomaly(
    "Delivery Time Outlier",
    orders["delivery_time_outlier"] == 1,
    delivered_mask
)


# --------------------------------------------------
# 4. EXCESSIVE DELIVERY DELAY
# --------------------------------------------------

orders["excessive_delay_flag"] = (
    delivered_mask
    & (orders["actual_delivery_minutes"] > 25)
).astype(int)

add_anomaly(
    "Excessive Delivery Delay",
    orders["excessive_delay_flag"] == 1,
    delivered_mask
)


# --------------------------------------------------
# 5. HIGH DISCOUNT DETECTION
# --------------------------------------------------

orders["discount_percentage"] = (
    orders["discount"]
    / orders["order_amount"]
    * 100
).round(2)

orders["high_discount_flag"] = (
    orders["discount_percentage"] >= 15
).astype(int)

add_anomaly(
    "High Discount Orders",
    orders["high_discount_flag"] == 1
)


# --------------------------------------------------
# 6. CONTRIBUTION PROFIT ANALYSIS
# --------------------------------------------------

items["total_product_cost"] = (
    items["quantity"] * items["unit_cost"]
).round(2)

order_cost = items.groupby(
    "order_id"
)["total_product_cost"].sum()

orders["total_product_cost"] = (
    orders["order_id"].map(order_cost)
).round(2)

orders["net_revenue"] = np.where(
    delivered_mask,
    orders["order_amount"]
    - orders["discount"]
    + orders["delivery_fee"],
    0
).round(2)

orders["contribution_profit"] = np.where(
    delivered_mask,
    orders["net_revenue"]
    - orders["total_product_cost"]
    - orders["delivery_cost"],
    0
).round(2)

orders["loss_making_order_flag"] = (
    delivered_mask
    & (orders["contribution_profit"] < 0)
).astype(int)

add_anomaly(
    "Loss Making Orders",
    orders["loss_making_order_flag"] == 1,
    delivered_mask
)


# --------------------------------------------------
# 7. PRODUCT PRICE OUTLIERS
# --------------------------------------------------

print("\n--- PRODUCT PRICE OUTLIERS ---")

products["price_outlier_flag"] = 0

for category, group in products.groupby("category"):

    flag, lower, upper = detect_outliers(
        group["selling_price"]
    )

    products.loc[
        group.index,
        "price_outlier_flag"
    ] = flag.astype(int)

add_anomaly(
    "Product Price Outlier",
    products["price_outlier_flag"] == 1
)


# --------------------------------------------------
# 8. INVENTORY ANOMALIES
# --------------------------------------------------

print("\n--- INVENTORY ANOMALIES ---")

inventory["out_of_stock_flag"] = (
    inventory["stock_quantity"] == 0
).astype(int)

inventory["low_stock_flag"] = (
    (inventory["stock_quantity"] > 0)
    & (
        inventory["stock_quantity"]
        <= inventory["reorder_level"]
    )
).astype(int)

inventory["overstock_flag"] = (
    inventory["stock_quantity"]
    > inventory["reorder_level"] * 3
).astype(int)

add_anomaly(
    "Out of Stock",
    inventory["out_of_stock_flag"] == 1
)

add_anomaly(
    "Low Stock",
    inventory["low_stock_flag"] == 1
)

add_anomaly(
    "Overstock",
    inventory["overstock_flag"] == 1
)


# --------------------------------------------------
# 9. INVENTORY WASTAGE OUTLIERS
# --------------------------------------------------

product_category = products.set_index(
    "product_id"
)["category"]

inventory_category = inventory["product_id"].map(
    product_category
)

inventory["wastage_outlier_flag"] = 0

for category, group in inventory.groupby(
    inventory_category
):

    flag, lower, upper = detect_outliers(
        group["wastage_quantity"]
    )

    inventory.loc[
        group.index,
        "wastage_outlier_flag"
    ] = flag.astype(int)

add_anomaly(
    "Inventory Wastage Outlier",
    inventory["wastage_outlier_flag"] == 1
)


# --------------------------------------------------
# 10. COMBINED ANOMALY FLAG
# --------------------------------------------------

order_anomaly_columns = [
    "order_amount_outlier",
    "delivery_time_outlier",
    "excessive_delay_flag",
    "high_discount_flag",
    "loss_making_order_flag"
]

orders["anomaly_count"] = orders[
    order_anomaly_columns
].sum(axis=1)

orders["combined_anomaly"] = (
    orders["anomaly_count"] > 0
).astype(int)

add_anomaly(
    "Combined Order Anomaly",
    orders["combined_anomaly"] == 1
)


# --------------------------------------------------
# 11. EXPORT ANOMALY REPORTS
# --------------------------------------------------

anomaly_df = pd.DataFrame(anomaly_summary)

anomaly_df.to_csv(
    reports_path / "anomaly_summary.csv",
    index=False
)

anomalous_orders = orders[
    orders["combined_anomaly"] == 1
]

anomalous_orders.to_csv(
    reports_path / "anomalous_orders.csv",
    index=False
)

inventory_anomalies = inventory[
    (
        inventory[
            [
                "out_of_stock_flag",
                "low_stock_flag",
                "overstock_flag",
                "wastage_outlier_flag"
            ]
        ].sum(axis=1)
    ) > 0
]

inventory_anomalies.to_csv(
    reports_path / "inventory_anomalies.csv",
    index=False
)

print("\n" + "=" * 60)
print("FINAL ANOMALY DETECTION SUMMARY")
print("=" * 60)

print(anomaly_df.to_string(index=False))

print("\nTotal Anomalous Orders:",
      len(anomalous_orders))

print("Total Inventory Anomalies:",
      len(inventory_anomalies))

print("\nAnomaly Detection Completed Successfully!")

print("Anomaly Reports Saved Successfully!")

# ==================================================
# STEP 5.10 - FEATURE ENGINEERING AND DATA EXPORT
# ==================================================

print("\n" + "=" * 60)
print("FEATURE ENGINEERING")
print("=" * 60)

# Stop export if previous validation checks failed

if any(
    result["status"] == "FAIL"
    for result in validation_results
):
    raise ValueError(
        "Data validation failed. Fix issues before export."
    )

# Fixed reference date based on inventory snapshot

reference_date = inventory["snapshot_date"].max()


# --------------------------------------------------
# 1. CUSTOMER FEATURE ENGINEERING
# --------------------------------------------------

customers["age_group"] = pd.cut(
    customers["age"],
    bins=[0, 17, 24, 34, 44, 54, 64, 120],
    labels=[
        "Under 18",
        "18-24",
        "25-34",
        "35-44",
        "45-54",
        "55-64",
        "65+"
    ]
)

customers["customer_tenure_days"] = (
    reference_date
    - customers["registration_date"]
).dt.days

print("Customer features created successfully!")


# --------------------------------------------------
# 2. PRODUCT FEATURE ENGINEERING
# --------------------------------------------------

products["unit_profit"] = (
    products["selling_price"]
    - products["cost_price"]
).round(2)

products["profit_margin_percentage"] = (
    products["unit_profit"]
    / products["selling_price"]
    * 100
).round(2)

products["is_perishable"] = (
    products["category"].isin([
        "Fruits & Vegetables",
        "Dairy & Breakfast",
        "Frozen Food"
    ])
).astype(int)

print("Product features created successfully!")


# --------------------------------------------------
# 3. DARK STORE FEATURE ENGINEERING
# --------------------------------------------------

stores["store_age_days"] = (
    reference_date
    - stores["opening_date"]
).dt.days

print("Dark Store features created successfully!")


# --------------------------------------------------
# 4. DELIVERY PARTNER FEATURE ENGINEERING
# --------------------------------------------------

partners["experience_days"] = (
    reference_date
    - partners["joining_date"]
).dt.days

print("Delivery Partner features created successfully!")


# --------------------------------------------------
# 5. ORDER DATE AND TIME FEATURES
# --------------------------------------------------

orders["order_date"] = (
    orders["order_datetime"].dt.date
)

orders["order_year"] = (
    orders["order_datetime"].dt.year
)

orders["order_month"] = (
    orders["order_datetime"].dt.month
)

orders["order_month_name"] = (
    orders["order_datetime"].dt.month_name()
)

orders["order_year_month"] = (
    orders["order_datetime"].dt.strftime("%Y-%m")
)

orders["order_day"] = (
    orders["order_datetime"].dt.day
)

orders["order_day_name"] = (
    orders["order_datetime"].dt.day_name()
)

orders["order_weekday_number"] = (
    orders["order_datetime"].dt.dayofweek + 1
)

orders["order_hour"] = (
    orders["order_datetime"].dt.hour
)

orders["order_quarter"] = (
    orders["order_datetime"].dt.quarter
)

orders["is_weekend"] = (
    orders["order_datetime"].dt.dayofweek >= 5
).astype(int)

orders["time_slot"] = pd.cut(
    orders["order_hour"],
    bins=[-1, 5, 11, 16, 21, 23],
    labels=[
        "Early Morning",
        "Morning",
        "Afternoon",
        "Evening",
        "Night"
    ]
)

orders["peak_hour_flag"] = (
    orders["order_hour"].isin([
        8, 9, 18, 19, 20, 21
    ])
).astype(int)

print("Order date and time features created!")


# --------------------------------------------------
# 6. DELIVERY PERFORMANCE FEATURES
# --------------------------------------------------

delivered_mask = (
    orders["order_status"] == "Delivered"
)

orders["delivery_delay_minutes"] = (
    orders["actual_delivery_minutes"]
    - orders["promised_delivery_minutes"]
).clip(lower=0)

orders["on_time_delivery_flag"] = (
    orders["actual_delivery_minutes"]
    <= orders["promised_delivery_minutes"]
).astype("Int64")

orders.loc[
    ~delivered_mask,
    "on_time_delivery_flag"
] = pd.NA

orders["delivery_performance"] = np.select(
    [
        ~delivered_mask,

        orders["actual_delivery_minutes"]
        <= orders["promised_delivery_minutes"],

        orders["actual_delivery_minutes"] <= 20,

        orders["actual_delivery_minutes"] <= 30
    ],
    [
        "Cancelled",
        "On Time",
        "Delayed",
        "Highly Delayed"
    ],
    default="Critical Delay"
)

print("Delivery performance features created!")


# --------------------------------------------------
# 7. ORDER FINANCIAL FEATURES
# --------------------------------------------------

orders["contribution_margin_percentage"] = (
    orders["contribution_profit"]
    .div(
        orders["net_revenue"].replace(0, np.nan)
    )
    * 100
).round(2)

orders["gross_profit"] = np.where(
    delivered_mask,
    orders["order_amount"]
    - orders["discount"]
    - orders["total_product_cost"],
    0
).round(2)

orders["total_items"] = orders["order_id"].map(
    items.groupby("order_id")["product_id"].count()
)

orders["total_quantity"] = orders["order_id"].map(
    items.groupby("order_id")["quantity"].sum()
)

orders["lost_sales_value"] = np.where(
    orders["order_status"] == "Cancelled",
    orders["order_amount"] - orders["discount"],
    0
).round(2)

print("Order financial features created!")


# --------------------------------------------------
# 8. ORDER ITEMS FEATURE ENGINEERING
# --------------------------------------------------

items["line_gross_profit_before_discount"] = (
    items["total_price"]
    - items["total_product_cost"]
).round(2)

items["line_margin_percentage"] = (
    items["line_gross_profit_before_discount"]
    / items["total_price"]
    * 100
).round(2)

print("Order Items features created successfully!")


# --------------------------------------------------
# 9. INVENTORY FEATURE ENGINEERING
# --------------------------------------------------

product_cost_map = products.set_index(
    "product_id"
)["cost_price"]

inventory["unit_cost"] = (
    inventory["product_id"].map(product_cost_map)
)

inventory["inventory_value"] = (
    inventory["stock_quantity"]
    * inventory["unit_cost"]
).round(2)

inventory["wastage_cost"] = (
    inventory["wastage_quantity"]
    * inventory["unit_cost"]
).round(2)

inventory["reorder_required_flag"] = (
    inventory["stock_quantity"]
    <= inventory["reorder_level"]
).astype(int)

inventory["suggested_reorder_quantity"] = (
    inventory["reorder_level"] * 2
    - inventory["stock_quantity"]
).clip(lower=0)

inventory.loc[
    inventory["reorder_required_flag"] == 0,
    "suggested_reorder_quantity"
] = 0

print("Inventory features created successfully!")


# --------------------------------------------------
# 10. EXPORT PROCESSED DATASETS
# --------------------------------------------------

print("\n" + "=" * 60)
print("EXPORTING PROCESSED DATASETS")
print("=" * 60)

export_summary = []

for name, df in datasets.items():

    file_path = processed_path / f"{name}.csv"

    df.to_csv(file_path, index=False)

    file_size_mb = (
        file_path.stat().st_size / (1024 ** 2)
    )

    export_summary.append({
        "dataset": name,
        "file_name": f"{name}.csv",
        "total_rows": len(df),
        "total_columns": len(df.columns),
        "file_size_mb": round(file_size_mb, 2),
        "export_status": "SUCCESS"
    })

    print(
        f"{name}.csv exported | "
        f"Rows: {len(df)} | "
        f"Columns: {len(df.columns)}"
    )

export_df = pd.DataFrame(export_summary)

export_df.to_csv(
    reports_path / "processed_data_summary.csv",
    index=False
)


# --------------------------------------------------
# 11. FINAL BUSINESS KPI SUMMARY
# --------------------------------------------------

total_orders = len(orders)

delivered_count = delivered_mask.sum()

cancelled_count = (
    orders["order_status"] == "Cancelled"
).sum()

total_revenue = orders["net_revenue"].sum()

total_profit = orders["contribution_profit"].sum()

on_time_rate = (
    orders.loc[
        delivered_mask,
        "on_time_delivery_flag"
    ].mean() * 100
)

contribution_margin = (
    total_profit / total_revenue * 100
)

kpi_summary = pd.DataFrame([
    {
        "metric": "Total Orders",
        "value": total_orders
    },
    {
        "metric": "Delivered Orders",
        "value": delivered_count
    },
    {
        "metric": "Cancelled Orders",
        "value": cancelled_count
    },
    {
        "metric": "Total Revenue",
        "value": round(total_revenue, 2)
    },
    {
        "metric": "Contribution Profit",
        "value": round(total_profit, 2)
    },
    {
        "metric": "Contribution Margin Percentage",
        "value": round(contribution_margin, 2)
    },
    {
        "metric": "On Time Delivery Percentage",
        "value": round(on_time_rate, 2)
    },
    {
        "metric": "Average Delivery Minutes",
        "value": round(
            orders["actual_delivery_minutes"].mean(),
            2
        )
    },
    {
        "metric": "Total Anomalous Orders",
        "value": orders["combined_anomaly"].sum()
    },
    {
        "metric": "Inventory Value",
        "value": round(
            inventory["inventory_value"].sum(),
            2
        )
    },
    {
        "metric": "Wastage Cost",
        "value": round(
            inventory["wastage_cost"].sum(),
            2
        )
    }
])

kpi_summary.to_csv(
    reports_path / "business_kpi_summary.csv",
    index=False
)


# --------------------------------------------------
# 12. FINAL OUTPUT
# --------------------------------------------------

print("\n" + "=" * 60)
print("FINAL PROCESSED DATA SUMMARY")
print("=" * 60)

print(export_df.to_string(index=False))

print("\nTotal Processed Datasets:", len(export_df))

print(
    "Total Processed Records:",
    export_df["total_rows"].sum()
)

print(
    "Total Processed Columns:",
    export_df["total_columns"].sum()
)

print("\n--- BUSINESS KPI SUMMARY ---")

print(
    kpi_summary.to_string(
        index=False,
        float_format=lambda x: f"{x:,.2f}"
    )
)

print("\nFeature Engineering Completed Successfully!")

print("All Processed Datasets Exported Successfully!")

print("DATA CLEANING PHASE COMPLETED!")