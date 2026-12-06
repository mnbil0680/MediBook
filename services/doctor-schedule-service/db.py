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


def serialize_doctor(row):
    return {
        "doctor_id": row["doctor_id"],
        "name": row["name"],
        "specialty": row["specialty"],
        "consultation_fee": round(float(row["consultation_fee"]), 2),
        "room": row["room"],
    }


def serialize_slot(row):
    slot_date = row["slot_date"]
    if hasattr(slot_date, "isoformat"):
        slot_date = slot_date.isoformat()

    start_time = row["start_time"]
    if isinstance(start_time, timedelta):
        start_time = (datetime.min + start_time).strftime("%H:%M")
    elif hasattr(start_time, "strftime"):
        start_time = start_time.strftime("%H:%M")
    else:
        start_time = str(start_time)[:5]

    return {
        "slot_id": row["slot_id"],
        "doctor_id": row["doctor_id"],
        "slot_date": slot_date,
        "start_time": start_time,
        "status": row["status"],
    }
