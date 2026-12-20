import pandas as pd
import random
from pathlib import Path

random.seed(42)

categories = {
    "Fruits & Vegetables": {
        "items": ["Apple", "Banana", "Tomato", "Potato", "Onion"],
        "brands": ["Farm Fresh", "Fresh Basket", "Nature Fresh", "Local Farm"],
        "sizes": ["250g", "500g", "1kg", "2kg", "5kg"],
        "price": (20, 250),
        "shelf_life": (3, 15)
    },
    "Dairy & Breakfast": {
        "items": ["Milk", "Curd", "Butter", "Paneer", "Cheese"],
        "brands": ["Amul", "Mother Dairy", "Gokul", "Britannia"],
        "sizes": ["100g", "200g", "250g", "500g", "1kg"],
        "price": (20, 400),
        "shelf_life": (5, 90)
    },
    "Snacks": {
        "items": ["Chips", "Biscuits", "Namkeen", "Cookies", "Popcorn"],
        "brands": ["Haldiram", "Parle", "Britannia", "Balaji"],
        "sizes": ["50g", "100g", "200g", "250g", "500g"],
        "price": (10, 250),
        "shelf_life": (60, 180)
    },
    "Beverages": {
        "items": ["Juice", "Cold Drink", "Soda", "Energy Drink", "Water"],
        "brands": ["Paper Boat", "Real", "B Natural", "Fresh Sip"],
        "sizes": ["200ml", "250ml", "500ml", "1L", "2L"],
        "price": (15, 200),
        "shelf_life": (90, 365)
    },
    "Grocery": {
        "items": ["Rice", "Dal", "Sugar", "Flour", "Salt"],
        "brands": ["Tata Sampann", "Fortune", "Aashirvaad", "Daily Fresh"],
        "sizes": ["250g", "500g", "1kg", "2kg", "5kg"],
        "price": (20, 800),
        "shelf_life": (180, 365)
    },
    "Personal Care": {
        "items": ["Shampoo", "Face Wash", "Body Wash", "Lotion", "Hand Wash"],
        "brands": ["Dove", "Nivea", "Himalaya", "Care Plus"],
        "sizes": ["50ml", "100ml", "200ml", "250ml", "500ml"],
        "price": (30, 600),
        "shelf_life": (365, 730)
    },
    "Household": {
        "items": ["Floor Cleaner", "Dishwash", "Liquid Detergent",
                  "Glass Cleaner", "Toilet Cleaner"],
        "brands": ["Clean Plus", "Lizol", "Vim", "Home Care"],
        "sizes": ["100ml", "250ml", "500ml", "1L", "2L"],
        "price": (30, 500),
        "shelf_life": (365, 730)
    },
    "Frozen Food": {
        "items": ["Frozen Peas", "French Fries", "Frozen Corn",
                  "Veg Nuggets", "Veg Momos"],
        "brands": ["McCain", "Safal", "Frozen Fresh", "Quick Bites"],
        "sizes": ["100g", "200g", "250g", "500g", "1kg"],
        "price": (50, 500),
        "shelf_life": (90, 365)
    },
    "Electronics": {
        "items": ["Charger", "USB Cable", "Earphones",
                  "Power Bank", "Adapter"],
        "brands": ["boAt", "Portronics", "Zebronics", "Tech Plus"],
        "sizes": ["Basic", "Standard", "Plus", "Pro", "Premium"],
        "price": (100, 2000),
        "shelf_life": (0, 0)
    },
    "Stationery": {
        "items": ["Pen", "Pencil", "Notebook", "Eraser", "Marker"],
        "brands": ["Classmate", "Camlin", "DOMS", "Cello"],
        "sizes": ["Pack 1", "Pack 2", "Pack 3", "Pack 5", "Pack 10"],
        "price": (10, 300),
        "shelf_life": (0, 0)
    }
}

products = []

for category, details in categories.items():

    for item in details["items"]:
        for brand in details["brands"]:
            for size in details["sizes"]:

                selling_price = random.randint(*details["price"])

                cost_price = round(
                    selling_price * random.uniform(0.60, 0.85), 2
                )

                product = {
                    "product_id": f"PROD{len(products)+1:05d}",
                    "product_name": f"{brand} {item} {size}",
                    "category": category,
                    "subcategory": item,
                    "brand": brand,
                    "cost_price": cost_price,
                    "selling_price": selling_price,
                    "shelf_life_days": random.randint(
                        *details["shelf_life"]
                    )
                }

                products.append(product)

df = pd.DataFrame(products)

output_path = Path(__file__).resolve().parents[1] / "data" / "raw"

output_path.mkdir(parents=True, exist_ok=True)

df.to_csv(output_path / "products.csv", index=False)

print("Products dataset generated successfully!")
print("Total Products:", len(df))
print(df.head())
print(df["category"].value_counts())