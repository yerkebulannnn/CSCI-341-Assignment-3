
import os
from pathlib import Path

from sqlalchemy import create_engine, text

url = os.environ["DATABASE_URL"]

if url.startswith("postgres://"):
    url = url.replace("postgres://", "postgresql+psycopg2://", 1)
elif url.startswith("postgresql://"):
    url = url.replace("postgresql://", "postgresql+psycopg2://", 1)

engine = create_engine(url)

base_dir = Path(__file__).parent

with engine.begin() as connection:
    exists = connection.execute(
        text("SELECT to_regclass('public.app_user')")
    ).scalar()

    if exists is None:
        print("Initializing database...")

        schema = (base_dir / "sql" / "schema.sql").read_text(
            encoding="utf-8"
        )
        seed = (base_dir / "sql" / "seed.sql").read_text(
            encoding="utf-8"
        )

        connection.exec_driver_sql(schema)
        connection.exec_driver_sql(seed)

        print("Database initialized successfully!")

    else:
        print("Database already exists. Skipping initialization.")
