import pandas as pd
import random
from faker import Faker
from pathlib import Path

fake = Faker("en_IN")

random.seed(42)
Faker.seed(42)

base_path = Path(__file__).resolve().parents[1]
data_path = base_path / "data" / "raw"

customers = pd.read_csv(data_path / "customers.csv")

cities = sorted(customers["city"].dropna().unique())

city_areas = {
    "Pune": [
        "Hinjewadi", "Wakad", "Baner",
        "Kharadi", "Hadapsar", "Kothrud"
    ],
    "Mumbai": [
        "Andheri", "Borivali", "Dadar",
        "Powai", "Kurla", "Malad"
    ],
    "Nashik": [
        "Panchavati", "Indira Nagar",
        "Nashik Road", "Satpur"
    ],
    "Nagpur": [
        "Dharampeth", "Manish Nagar",
        "Sitabuldi", "Civil Lines"
    ],
    "Kolhapur": [
        "Rajarampuri", "Shahupuri",
        "Tarabai Park", "Kasaba Bawada"
    ],
    "Dhule": [
        "Deopur", "Walwadi",
        "Mohadi", "Old Dhule"
    ],
    "Sambhaji Nagar": [
        "CIDCO", "Waluj",
        "Garkheda", "Satara Parisar"
    ],
    "Bhusawal": [
        "Jamner Road", "Yawal Road",
        "Nashirabad Road", "Railway Colony"
    ],
}

store_distribution = {
    "Pune": 13,
    "Mumbai": 12,
    "Nashik": 8,
    "Nagpur": 5,
    "Sambhaji Nagar": 4,
    "Kolhapur": 3,
    "Dhule": 3,
    "Bhusawal": 2
}

stores = []
i = 1

for city, count in store_distribution.items():

    for _ in range(count):

        area = random.choice(
            city_areas.get(
                city, ["Central Area", "Zone A", "Zone B"]
            )
        )

        store = {
            "store_id": f"STORE{i:03d}",
            "store_name": f"FM {city} {area} {i:03d}",
            "city": city,
            "area": area,
            "opening_date": fake.date_between(
                start_date="-1y",
                end_date="today"
            ),
            "store_capacity": random.randint(5000, 20000)
        }

        stores.append(store)
        i += 1

df = pd.DataFrame(stores)

df.to_csv(data_path / "dark_stores.csv", index=False)

print("Dark Stores dataset generated successfully!")
print("Total Stores:", len(df))
print(df.head())

print("\nCity-wise Store Count:")
print(df["city"].value_counts())