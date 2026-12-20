import pandas as pd
import random
from pathlib import Path
from datetime import datetime, timedelta

random.seed(200)

base_path = Path(__file__).resolve().parents[1]
data_path = base_path / "data" / "raw"

customers = pd.read_csv(
    data_path / "customers.csv",
    parse_dates=["registration_date"]
)

stores = pd.read_csv(
    data_path / "dark_stores.csv",
    parse_dates=["opening_date"]
)

partners = pd.read_csv(
    data_path / "delivery_partners.csv",
    parse_dates=["joining_date"]
)

order_distribution = {
    "Pune": 15000,
    "Mumbai": 14000,
    "Nashik": 8000,
    "Nagpur": 4500,
    "Sambhaji Nagar": 3000,
    "Kolhapur": 2500,
    "Dhule": 2000,
    "Bhusawal": 1000
}

payment_methods = [
    "UPI",
    "Cash on Delivery",
    "Credit Card",
    "Debit Card",
    "Wallet"
]

cancellation_reasons = [
    "Customer Cancelled",
    "Product Out of Stock",
    "Payment Failed",
    "Delivery Partner Unavailable",
    "Store Operational Issue"
]

hours = list(range(6, 24))

hour_weights = [
    2, 4, 8, 9, 6, 5,
    7, 7, 4, 3, 4, 5,
    8, 10, 12, 10, 5, 2
]

customers_by_city = {
    city: group.to_dict("records")
    for city, group in customers.groupby("city")
}

stores_by_city = {
    city: group.to_dict("records")
    for city, group in stores.groupby("city")
}

partners_by_store = {
    store_id: group.to_dict("records")
    for store_id, group in partners.groupby("store_id")
}

orders = []

i = 1

today = datetime.now()

for city, count in order_distribution.items():

    for _ in range(count):

        customer = random.choice(
            customers_by_city[city]
        )

        store = random.choice(
            stores_by_city[city]
        )

        partner = random.choice(
            partners_by_store[store["store_id"]]
        )

        earliest_date = max(
            customer["registration_date"],
            store["opening_date"],
            partner["joining_date"]
        ).to_pydatetime()

        available_days = (today - earliest_date).days

        while True:

            order_date = earliest_date + timedelta(
                days=random.randint(0, available_days)
            )

            hour = random.choices(
                hours,
                weights=hour_weights,
                k=1
            )[0]

            order_datetime = order_date.replace(
                hour=hour,
                minute=random.randint(0, 59),
                second=random.randint(0, 59)
            )

            if order_datetime <= today - timedelta(minutes=60):
                break

            if available_days == 0:
                order_datetime = earliest_date
                break

        order_status = random.choices(
            ["Delivered", "Cancelled"],
            weights=[94, 6],
            k=1
        )[0]

        promised_delivery_minutes = 10

        if order_status == "Delivered":

            actual_delivery_minutes = random.choices(
                [
                    random.randint(5, 10),
                    random.randint(11, 20),
                    random.randint(21, 40)
                ],
                weights=[70, 25, 5],
                k=1
            )[0]

            delivery_datetime = (
                order_datetime + timedelta(
                    minutes=actual_delivery_minutes
                )
            )

            cancellation_reason = None

            delivery_cost = random.randint(20, 60)

            delivery_fee = random.choice(
                [0, 0, 10, 15, 20, 30]
            )

        else:

            actual_delivery_minutes = None
            delivery_datetime = None

            cancellation_reason = random.choice(
                cancellation_reasons
            )

            delivery_cost = 0
            delivery_fee = 0

        order = {
            "order_id": f"ORD{i:06d}",
            "customer_id": customer["customer_id"],
            "store_id": store["store_id"],
            "partner_id": (
                partner["partner_id"]
                if order_status == "Delivered"
                else None
            ),
            "order_datetime": order_datetime,
            "delivery_datetime": delivery_datetime,
            "promised_delivery_minutes": promised_delivery_minutes,
            "actual_delivery_minutes": actual_delivery_minutes,
            "order_status": order_status,
            "payment_method": random.choices(
                payment_methods,
                weights=[65, 15, 8, 7, 5],
                k=1
            )[0],
            "order_amount": 0,
            "discount": 0,
            "delivery_fee": delivery_fee,
            "delivery_cost": delivery_cost,
            "cancellation_reason": cancellation_reason
        }

        orders.append(order)

        i += 1

df = pd.DataFrame(orders)

df.to_csv(
    data_path / "orders.csv",
    index=False
)

print("Orders dataset generated successfully!")
print("Total Orders:", len(df))

print("\nSample Orders:")
print(df.head())

print("\nOrder Status Distribution:")
print(df["order_status"].value_counts())

print("\nPayment Method Distribution:")
print(df["payment_method"].value_counts())

print("\nCity-wise Order Count:")

merged_df = df.merge(
    stores[["store_id", "city"]],
    on="store_id",
    how="left"
)

print(merged_df["city"].value_counts())

print("\nAverage Delivery Time:")
print(
    round(df["actual_delivery_minutes"].mean(), 2),
    "Minutes"
)