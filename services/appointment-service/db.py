from datetime import datetime, timedelta

import mysql.connector

from config import Config


def get_db_connection():
    return mysql.connector.connect(
        host=Config.DB_HOST,
        port=Config.DB_PORT,
        user=Config.DB_USER,
        password=Config.DB_PASSWORD,
        database=Config.DB_NAME,
    )


def _iso(value):
    if value is None:
        return None
    if hasattr(value, "isoformat"):
        return value.isoformat()
    return str(value)


def _time(value):
    if value is None:
        return None
    if isinstance(value, timedelta):
        return (datetime.min + value).strftime("%H:%M")
    if hasattr(value, "strftime"):
        return value.strftime("%H:%M")
    return str(value)[:5]


def serialize_appointment(row):
    if row is None:
        return None

    appointment = {
        "appointment_id": row["appointment_id"],
        "patient_id": row["patient_id"],
        "doctor_id": row["doctor_id"],
        "slot_id": row["slot_id"],
        "reason": row["reason"],
        "status": row["status"],
        "created_at": _iso(row.get("created_at")),
        "updated_at": _iso(row.get("updated_at")),
    }
    # Callers may supply slot fields from the Doctor & Schedule API.
    if "slot_date" in row:
        appointment["slot_date"] = _iso(row["slot_date"])
    if "start_time" in row:
        appointment["start_time"] = _time(row["start_time"])
    return appointment
