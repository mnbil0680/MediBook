import os
import mysql.connector

TEAM_NUMBER = int(os.getenv("TEAM_NUMBER", "0"))

DB_CONFIG = {
    "host": os.getenv("DB_HOST", "localhost"),
    "port": int(os.getenv("DB_PORT", "3306")),
    "user": os.getenv("DB_USER", "clinic_user"),
    "password": os.getenv("DB_PASSWORD", "clinic_pass"),
    "database": os.getenv("DB_NAME", "clinic_system"),
}

BILLING_SERVICE_URL = os.getenv("BILLING_SERVICE_URL", "http://localhost:5003")
APPOINTMENT_SERVICE_URL = os.getenv("APPOINTMENT_SERVICE_URL", "http://localhost:5001")

def get_db_connection():
    return mysql.connector.connect(**DB_CONFIG)