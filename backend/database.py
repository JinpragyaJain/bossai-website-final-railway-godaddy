import os
import psycopg
from psycopg.rows import dict_row
from dotenv import load_dotenv

load_dotenv()

DATABASE_URL = os.getenv("DATABASE_URL")


def get_db_connection():
    if not DATABASE_URL:
        raise RuntimeError("DATABASE_URL is not set in environment variables.")
    return psycopg.connect(DATABASE_URL, row_factory=dict_row)


def init_db():
    create_table_sql = """
    CREATE TABLE IF NOT EXISTS enquiries (
        id SERIAL PRIMARY KEY,
        reference_id VARCHAR(32) UNIQUE NOT NULL,
        first_name VARCHAR(100) NOT NULL,
        last_name VARCHAR(100) NOT NULL,
        email VARCHAR(255) NOT NULL,
        country_code VARCHAR(16) NOT NULL,
        phone_number VARCHAR(32) NOT NULL,
        job_title VARCHAR(150) NOT NULL,
        company VARCHAR(150) NOT NULL,
        country VARCHAR(100) NOT NULL,
        pincode VARCHAR(24) NOT NULL,
        address TEXT,
        inquiry_type VARCHAR(100) NOT NULL,
        comments TEXT NOT NULL,
        submitted_at_utc TIMESTAMPTZ NOT NULL DEFAULT NOW(),
        submitted_at_ist VARCHAR(40) NOT NULL,
        client_ip VARCHAR(64),
        inferred_location VARCHAR(150),
        user_agent TEXT,
        source_page VARCHAR(255),
        email_ack_sent BOOLEAN NOT NULL DEFAULT FALSE,
        hr_notified BOOLEAN NOT NULL DEFAULT FALSE
    );
    CREATE INDEX IF NOT EXISTS idx_enquiries_email ON enquiries(email);
    CREATE INDEX IF NOT EXISTS idx_enquiries_submitted_at ON enquiries(submitted_at_utc DESC);
    """
    with get_db_connection() as conn:
        with conn.cursor() as cur:
            cur.execute(create_table_sql)
        conn.commit()