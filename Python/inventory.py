import pandas as pd
import random
from pathlib import Path
from datetime import date

random.seed(400)

base_path = Path(__file__).resolve().parents[1]
data_path = base_path / "data" / "raw"

stores = pd.read_csv(data_path / "dark_stores.csv")
products = pd.read_csv(data_path / "products.csv")

inventory = []

i = 1

snapshot_date = date.today()

perishable_categories = [
    "Fruits & Vegetables",
    "Dairy & Breakfast",
    "Frozen Food"
]

product_records = products.to_dict("records")

for store in stores.to_dict("records"):

    selected_products = random.sample(
        product_records, 200
    )

    for product in selected_products:

        reorder_level = random.randint(5, 15)

        stock_status = random.choices(
            [
                "Healthy Stock",
                "Low Stock",
                "Out of Stock",
                "Overstock"
            ],
            weights=[70, 15, 10, 5],
            k=1
        )[0]

        if stock_status == "Out of Stock":

            stock_quantity = 0

        elif stock_status == "Low Stock":

            stock_quantity = random.randint(
                1, reorder_level
            )

        elif stock_status == "Healthy Stock":

            stock_quantity = random.randint(
                reorder_level + 1,
                reorder_level * 3
            )

        else:

            stock_quantity = random.randint(
                reorder_level * 3 + 1,
                reorder_level * 5
            )

        if product["category"] in perishable_categories:

            wastage_quantity = random.choices(
                [0, 1, 2, 3, 4, 5],
                weights=[65, 15, 10, 5, 3, 2],
                k=1
            )[0]

        else:

            wastage_quantity = random.choices(
                [0, 1, 2],
                weights=[95, 4, 1],
                k=1
            )[0]

        record = {
            "inventory_id": f"INV{i:06d}",
            "store_id": store["store_id"],
            "product_id": product["product_id"],
            "snapshot_date": snapshot_date,
            "stock_quantity": stock_quantity,
            "reorder_level": reorder_level,
            "wastage_quantity": wastage_quantity,
            "stock_status": stock_status
        }

        inventory.append(record)

        i += 1

df = pd.DataFrame(inventory)

df.to_csv(
    data_path / "inventory.csv",
    index=False
)

print("Inventory dataset generated successfully!")
print("Total Inventory Records:", len(df))

print("\nSample Inventory Records:")
print(df.head())

print("\nStock Status Distribution:")
print(df["stock_status"].value_counts())

print("\nTotal Available Stock:")
print(df["stock_quantity"].sum())

print("\nTotal Wastage Quantity:")
print(df["wastage_quantity"].sum())

merged_df = df.merge(
    products[["product_id", "category", "cost_price"]],
    on="product_id",
    how="left"
)

merged_df["inventory_value"] = (
    merged_df["stock_quantity"]
    * merged_df["cost_price"]
)

merged_df["wastage_cost"] = (
    merged_df["wastage_quantity"]
    * merged_df["cost_price"]
)

print("\nTotal Inventory Value:")
print(f"Rs. {merged_df['inventory_value'].sum():,.2f}")

print("\nTotal Wastage Cost:")
print(f"Rs. {merged_df['wastage_cost'].sum():,.2f}")

print("\nCategory-wise Wastage:")
print(
    merged_df.groupby("category")["wastage_quantity"]
    .sum()
    .sort_values(ascending=False)
)

print("\nData Quality Validation:")

print(
    "Duplicate Inventory IDs:",
    df["inventory_id"].duplicated().sum()
)

print(
    "Duplicate Store-Product Records:",
    df.duplicated(
        subset=["store_id", "product_id", "snapshot_date"]
    ).sum()
)

print(
    "Negative Stock Records:",
    (df["stock_quantity"] < 0).sum()
)

print(
    "Invalid Product IDs:",
    (~df["product_id"].isin(products["product_id"])).sum()
)

print(
    "Invalid Store IDs:",
    (~df["store_id"].isin(stores["store_id"])).sum()
)

store_stock = df.groupby(
    "store_id"
)["stock_quantity"].sum()

capacity_check = stores.set_index(
    "store_id"
)["store_capacity"]

print(
    "Stores Exceeding Capacity:",
    (store_stock > capacity_check.reindex(store_stock.index)).sum()
)