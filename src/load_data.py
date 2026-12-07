
import pandas as pd
import mysql.connector
from pathlib import Path

# ==========================================
# 1. PROJECT PATH
# ==========================================

BASE_PATH = Path(__file__).resolve().parent.parent
DATA_PATH = BASE_PATH / "data" / "processed"

REVIEWS_FILE = DATA_PATH / "reviews_cleaned.csv"

print("Data folder:", DATA_PATH)
print("Reviews file exists:", REVIEWS_FILE.exists())

if not REVIEWS_FILE.exists():
    raise FileNotFoundError(f"File not found: {REVIEWS_FILE}")


# ==========================================
# 2. READ CLEANED REVIEWS
# ==========================================

reviews = pd.read_csv(
    REVIEWS_FILE,
    dtype={
        "review_id": "string",
        "order_id": "string"
    }
)

print("\nCSV records:", len(reviews))
print("CSV columns:", reviews.columns.tolist())


# ==========================================
# 3. PREPARE DATA
# ==========================================

date_columns = [
    "review_creation_date",
    "review_answer_timestamp"
]

for col in date_columns:
    reviews[col] = pd.to_datetime(
        reviews[col],
        errors="coerce"
    )

reviews = reviews.astype(object).where(
    pd.notna(reviews), None
)


# ==========================================
# 4. MYSQL CONNECTION
# ==========================================

connection = mysql.connector.connect(
    host="localhost",
    user="root",
    password="Prabhas@12",
    database="pulseroute_db"
)

cursor = connection.cursor()

try:

    # ======================================
    # 5. CHECK EXISTING RECORDS
    # ======================================

    cursor.execute("SELECT COUNT(*) FROM reviews")
    existing_count = cursor.fetchone()[0]

    print("\nExisting reviews records:", existing_count)

    if existing_count > 0:
        raise Exception(
            "Reviews table is not empty. "
            "Loading stopped to prevent duplicate records."
        )

    # ======================================
    # 6. INSERT REVIEWS
    # ======================================

    columns = [
        "review_id",
        "order_id",
        "review_score",
        "review_comment_title",
        "review_comment_message",
        "review_creation_date",
        "review_answer_timestamp"
    ]

    query = """
        INSERT INTO reviews (
            review_id,
            order_id,
            review_score,
            review_comment_title,
            review_comment_message,
            review_creation_date,
            review_answer_timestamp
        )
        VALUES (%s, %s, %s, %s, %s, %s, %s)
    """

    records = list(
        reviews[columns].itertuples(index=False, name=None)
    )

    cursor.executemany(query, records)
    connection.commit()

    print("\nReviews records inserted:", cursor.rowcount)

    # ======================================
    # 7. VERIFY INSERTION
    # ======================================

    cursor.execute("SELECT COUNT(*) FROM reviews")
    total_records = cursor.fetchone()[0]

    print("Total records in MySQL:", total_records)

    cursor.execute("""
        SELECT
            review_id,
            order_id,
            review_score,
            review_comment_title,
            review_creation_date
        FROM reviews
        LIMIT 5
    """)

    print("\nFirst 5 reviews:")
    for row in cursor.fetchall():
        print(row)

except Exception as e:
    connection.rollback()
    print("\nLoading failed:", e)

finally:
    cursor.close()
    connection.close()
    print("\nMySQL connection closed.")
