import mysql.connector
import pandas as pd

from mysql.connector import Error
from pathlib import Path
from getpass import getpass
from time import perf_counter
from decimal import Decimal

# ==========================================
# 1. PROJECT PATH
# ==========================================

base_path = Path(__file__).resolve().parents[1]

processed_path = base_path / "data" / "processed"
reports_path = base_path / "reports"

reports_path.mkdir(parents=True, exist_ok=True)

# ==========================================
# 2. DATASET CONFIGURATION
# ==========================================

datasets = {
    "customers": 10000,
    "products": 1000,
    "dark_stores": 50,
    "delivery_partners": 300,
    "orders": 50000,
    "order_items": 149688,
    "inventory": 10000
}

batch_size = 1000

connection = None
cursor = None

import_results = []

start_time = perf_counter()

try:

    # ======================================
    # 3. MYSQL CONNECTION
    # ======================================

    connection = mysql.connector.connect(
        host="localhost",
        port=3306,
        user="root",
        password=getpass("Enter MySQL Password: "),
        database="flipkart_minutes_db",
        autocommit=False
    )

    cursor = connection.cursor()

    print("\nMySQL Connection Successful!")

    cursor.execute("SELECT VERSION()")
    print("MySQL Version:", cursor.fetchone()[0])

    # ======================================
    # 4. PRE-IMPORT VALIDATION
    # ======================================

    print("\n" + "=" * 60)
    print("PRE-IMPORT VALIDATION")
    print("=" * 60)

    # Verify primary and foreign keys

    cursor.execute("""
        SELECT CONSTRAINT_TYPE, COUNT(*)
        FROM information_schema.TABLE_CONSTRAINTS
        WHERE TABLE_SCHEMA = DATABASE()
        GROUP BY CONSTRAINT_TYPE
    """)

    constraints = dict(cursor.fetchall())

    if constraints.get("PRIMARY KEY", 0) != 7:
        raise ValueError("Expected 7 Primary Keys")

    if constraints.get("FOREIGN KEY", 0) != 8:
        raise ValueError("Expected 8 Foreign Keys")

    print("Primary Keys: 7 - PASS")
    print("Foreign Keys: 8 - PASS")

    # Check files and existing table records

    for table_name in datasets:

        file_path = processed_path / f"{table_name}.csv"

        if not file_path.exists():
            raise FileNotFoundError(
                f"File not found: {file_path}"
            )

        cursor.execute(
            f"SELECT COUNT(*) FROM `{table_name}`"
        )

        existing_rows = cursor.fetchone()[0]

        if existing_rows > 0:
            raise ValueError(
                f"{table_name} already contains "
                f"{existing_rows} records. Import stopped."
            )

        print(f"{table_name}: Ready for Import")

    # ======================================
    # 5. BULK DATA IMPORT
    # ======================================

    print("\n" + "=" * 60)
    print("BULK DATA IMPORT STARTED")
    print("=" * 60)

    for table_name, expected_rows in datasets.items():

        table_start = perf_counter()

        file_path = processed_path / f"{table_name}.csv"

        print(f"\nImporting: {table_name}")

        # Read CSV without losing decimal precision

        df = pd.read_csv(
            file_path,
            dtype=str,
            keep_default_na=False
        )

        total_rows = len(df)

        if total_rows != expected_rows:
            raise ValueError(
                f"Row count mismatch in {table_name}"
            )

        # Read SQL column names and data types

        cursor.execute(
            f"SHOW COLUMNS FROM `{table_name}`"
        )

        schema = cursor.fetchall()

        sql_columns = {
            row[0]: row[1] for row in schema
        }

        csv_columns = df.columns.tolist()

        if set(csv_columns) != set(sql_columns):
            raise ValueError(
                f"Column mismatch in {table_name}"
            )

        # Prepare INSERT query

        columns = ", ".join(
            f"`{col}`" for col in csv_columns
        )

        placeholders = ", ".join(
            ["%s"] * len(csv_columns)
        )

        insert_query = f"""
            INSERT INTO `{table_name}`
            ({columns})
            VALUES ({placeholders})
        """

        # Convert CSV values into SQL-compatible values

        def convert_value(value, column):

            if value == "":
                return None

            data_type = sql_columns[column].lower()

            if data_type.startswith(
                ("int", "tinyint", "bigint", "smallint")
            ):
                return int(Decimal(value))

            if data_type.startswith("decimal"):
                return Decimal(value)

            return value

        inserted_rows = 0

        # Insert records in batches

        for start in range(0, total_rows, batch_size):

            batch = df.iloc[start:start + batch_size]

            records = [
                tuple(
                    convert_value(value, column)
                    for value, column in zip(
                        row, csv_columns
                    )
                )
                for row in batch.itertuples(
                    index=False,
                    name=None
                )
            ]

            cursor.executemany(
                insert_query,
                records
            )

            inserted_rows += cursor.rowcount

            print(
                f"\rInserted: {inserted_rows:,}"
                f" / {total_rows:,}",
                end="",
                flush=True
            )

        # Validate imported record count

        cursor.execute(
            f"SELECT COUNT(*) FROM `{table_name}`"
        )

        actual_rows = cursor.fetchone()[0]

        if actual_rows != expected_rows:
            raise ValueError(
                f"Import validation failed: {table_name}"
            )

        elapsed = round(
            perf_counter() - table_start, 2
        )

        import_results.append({
            "table_name": table_name,
            "expected_rows": expected_rows,
            "imported_rows": actual_rows,
            "total_columns": len(csv_columns),
            "execution_seconds": elapsed,
            "status": "SUCCESS"
        })

        print(f"\n{table_name}: SUCCESS")

    # ======================================
    # 6. COMMIT TRANSACTION
    # ======================================

    connection.commit()

    print("\nAll Database Changes Committed!")

except Exception as e:

    if connection is not None and connection.is_connected():

        connection.rollback()

        print("\nTransaction Rolled Back!")

    print("Import Failed!")
    print("Error:", e)

    raise SystemExit(1)

finally:

    if cursor is not None:
        cursor.close()

    if connection is not None and connection.is_connected():

        connection.close()

        print("MySQL Connection Closed.")

# ==========================================
# 7. FINAL IMPORT REPORT
# ==========================================

report_df = pd.DataFrame(import_results)

report_df.to_csv(
    reports_path / "database_import_report.csv",
    index=False
)

total_time = round(
    perf_counter() - start_time, 2
)

print("\n" + "=" * 60)
print("FINAL DATABASE IMPORT SUMMARY")
print("=" * 60)

print(report_df.to_string(index=False))

print("\nTotal Tables:", len(report_df))

print(
    "Total Imported Records:",
    f"{report_df['imported_rows'].sum():,}"
)

print(
    "Total Columns:",
    report_df["total_columns"].sum()
)

print("Total Execution Time:", total_time, "Seconds")

print("\nDatabase Import Completed Successfully!")
print("Import Report Saved Successfully!")