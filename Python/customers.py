import pandas as pd 
import random
from faker import Faker
from pathlib import Path

fake= Faker("en_IN")

random.seed(42)
Faker.seed(42)

cities = [
    "Pune",
    "Mumbai",
    "Dhule",
    "Nashik",
    "Kolhapur",
    "Nagpur",
    "Sambhaji Nagar",
    "Bhusawal"
]

customers = []

for i in range(1 ,10001):

    customer = {
        "customer_id": f"CUST{i:05d}",
        "customer_name": fake.name(),
        "gender": random.choice(["Male", "Female", "Other"]),
        "age": random.randint(18, 65),
        "city": random.choice(cities),
        "registration_date": fake.date_between(
            start_date="-2y",
            end_date="today"
        )
    }

    customers.append(customer)

df = pd.DataFrame(customers)

output_path = Path(__file__).resolve().parents[1] / "data" / "raw"

output_path.mkdir(parents=True, exist_ok=True)

df.to_csv(output_path / "customers.csv", index=False)

print("Customers dataset generated successfully!")
print("Total Customers:", len(df))
print(df.head())
