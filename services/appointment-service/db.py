
import os
import mysql.connector


def get_db_connection():

    return mysql.connector.connect(
        host=os.environ.get("DB_HOST", "localhost"),
        port=int(os.environ.get("DB_PORT", 3306)),
        user=os.environ.get("DB_USER", "root"),
        password=os.environ.get("DB_PASSWORD", "125698745ash"),
        database=os.environ.get("DB_NAME", "clinic_system"),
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

def serialize_appointment(row):

    if row is None:
        return None

    created_at = row["created_at"]
    updated_at = row["updated_at"]

    if hasattr(created_at, "isoformat"):
        created_at = created_at.isoformat()

    if hasattr(updated_at, "isoformat"):
        updated_at = updated_at.isoformat()

    return {
        "appointment_id": row["appointment_id"],
        "patient_id": row["patient_id"],
        "doctor_id": row["doctor_id"],
        "slot_id": row["slot_id"],
        "reason": row["reason"],
        "status": row["status"],
        "created_at": created_at,
        "updated_at": updated_at,
    }
