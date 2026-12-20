import pandas as pd
import random
from pathlib import Path

random.seed(300)

base_path = Path(__file__).resolve().parents[1]
data_path = base_path / "data" / "raw"

orders = pd.read_csv(data_path / "orders.csv")
products = pd.read_csv(data_path / "products.csv")

category_weights = {
    "Grocery": 22,
    "Dairy & Breakfast": 18,
    "Fruits & Vegetables": 17,
    "Snacks": 12,
    "Beverages": 10,
    "Personal Care": 6,
    "Household": 5,
    "Frozen Food": 5,
    "Electronics": 3,
    "Stationery": 2
}

products_by_category = {
    category: group.to_dict("records")
    for category, group in products.groupby("category")
}

categories = list(category_weights.keys())
weights = list(category_weights.values())

order_items = []

order_amounts = {}
order_discounts = {}

i = 1

for order in orders.to_dict("records"):

    order_id = order["order_id"]

    number_of_items = random.randint(1, 5)

    selected_products = set()

    order_amount = 0

    for _ in range(number_of_items):

        while True:

            category = random.choices(
                categories,
                weights=weights,
                k=1
            )[0]

            product = random.choice(
                products_by_category[category]
            )

            if product["product_id"] not in selected_products:
                break

        selected_products.add(product["product_id"])

        quantity = random.choices(
            [1, 2, 3],
            weights=[70, 25, 5],
            k=1
        )[0]

        unit_price = product["selling_price"]
        unit_cost = product["cost_price"]

        total_price = round(
            quantity * unit_price, 2
        )

        item = {
            "order_item_id": f"ITEM{i:07d}",
            "order_id": order_id,
            "product_id": product["product_id"],
            "quantity": quantity,
            "unit_price": unit_price,
            "unit_cost": unit_cost,
            "total_price": total_price
        }

        order_items.append(item)

        order_amount += total_price

        i += 1

    discount_percentage = random.choices(
        [0, 5, 10, 15],
        weights=[50, 25, 20, 5],
        k=1
    )[0]

    discount = round(
        order_amount * discount_percentage / 100, 2
    )

    order_amounts[order_id] = round(order_amount, 2)

    order_discounts[order_id] = discount

df = pd.DataFrame(order_items)

df.to_csv(
    data_path / "order_items.csv",
    index=False
)

orders["order_amount"] = orders["order_id"].map(
    order_amounts
)

orders["discount"] = orders["order_id"].map(
    order_discounts
)

orders.to_csv(
    data_path / "orders.csv",
    index=False
)

delivered_orders = orders[
    orders["order_status"] == "Delivered"
]

total_revenue = (
    delivered_orders["order_amount"]
    - delivered_orders["discount"]
    + delivered_orders["delivery_fee"]
).sum()

delivered_items = df[
    df["order_id"].isin(delivered_orders["order_id"])
]

total_product_cost = (
    delivered_items["quantity"]
    * delivered_items["unit_cost"]
).sum()

total_delivery_cost = delivered_orders[
    "delivery_cost"
].sum()

contribution_profit = (
    total_revenue
    - total_product_cost
    - total_delivery_cost
)

print("Order Items dataset generated successfully!")
print("Total Order Items:", len(df))

print("\nSample Order Items:")
print(df.head())

print("\nOrders dataset updated successfully!")

print("\nTotal Units Ordered:")
print(df["quantity"].sum())

print("\nTotal Revenue:")
print(f"Rs. {total_revenue:,.2f}")

print("\nTotal Product Cost:")
print(f"Rs. {total_product_cost:,.2f}")

print("\nTotal Delivery Cost:")
print(f"Rs. {total_delivery_cost:,.2f}")

print("\nContribution Profit:")
print(f"Rs. {contribution_profit:,.2f}")

print("\nCategory-wise Ordered Quantity:")

merged_df = df.merge(
    products[["product_id", "category"]],
    on="product_id",
    how="left"
)

print(
    merged_df.groupby("category")["quantity"]
    .sum()
    .sort_values(ascending=False)
)

print("\nData Quality Validation:")

calculated_amounts = df.groupby(
    "order_id"
)["total_price"].sum()

validation = orders["order_id"].map(
    calculated_amounts
)

print(
    "Order Amount Match:",
    orders["order_amount"].round(2).equals(
        validation.round(2)
    )
)

print(
    "Duplicate Item IDs:",
    df["order_item_id"].duplicated().sum()
)

print(
    "Duplicate Products Within Orders:",
    df.duplicated(
        subset=["order_id", "product_id"]
    ).sum()
)