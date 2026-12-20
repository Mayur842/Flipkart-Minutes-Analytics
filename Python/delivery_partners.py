import pandas as pd
import random
from faker import Faker
from pathlib import Path
from datetime import date

fake = Faker("en_IN")

random.seed(42)
Faker.seed(100)

base_path = Path(__file__).resolve().parents[1]
data_path = base_path / "data" / "raw"

stores = pd.read_csv(data_path / "dark_stores.csv")

delivery_partners = []

i = 1

for _, store in stores.iterrows():

    opening_date = pd.to_datetime(
        store["opening_date"]
    ).date()

    for _ in range(6):

        partner = {
            "partner_id": f"DP{i:04d}",
            "partner_name": fake.name(),
            "store_id": store["store_id"],
            "joining_date": fake.date_between(
                start_date=opening_date,
                end_date=date.today()
            ),
            "vehicle_type": random.choices(
                ["Bike", "Scooter", "Electric Scooter"],
                weights=[50, 30, 20],
                k=1
            )[0]
        }

        delivery_partners.append(partner)

        i += 1

df = pd.DataFrame(delivery_partners)

df.to_csv(
    data_path / "delivery_partners.csv",
    index=False
)

print("Delivery Partners dataset generated successfully!")
print("Total Delivery Partners:", len(df))
print(df.head())

print("\nVehicle-wise Partner Count:")
print(df["vehicle_type"].value_counts())

print("\nCity-wise Partner Count:")

merged_df = df.merge(
    stores[["store_id", "city"]],
    on="store_id",
    how="left"
)

print(merged_df["city"].value_counts())