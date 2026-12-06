from datetime import datetime

import mysql.connector
from flask import Flask, jsonify, request

from config import Config
from db import get_db_connection, serialize_doctor, serialize_slot

app = Flask(__name__)
app.config.from_object(Config)


def error_response(status_code, code, message):
    """Return the standard JSON error payload required across all services."""
    return jsonify({"error": {"code": code, "message": message}}), status_code


@app.errorhandler(mysql.connector.Error)
def handle_database_error(_error):
    return error_response(
        503, "SERVICE_UNAVAILABLE", "Doctor database is unavailable"
    )


@app.errorhandler(404)
def handle_not_found(_error):
    return error_response(404, "NOT_FOUND", "Endpoint not found")


@app.errorhandler(405)
def handle_method_not_allowed(_error):
    return error_response(405, "METHOD_NOT_ALLOWED", "Method not allowed")


@app.errorhandler(500)
def handle_internal_error(_error):
    return error_response(500, "INTERNAL_ERROR", "An unexpected server error occurred")


def _transition_slot_status(slot_id, from_status, to_status, conflict_code, conflict_message):
    """Atomically transition a slot's status, returning 404 if missing or 409 on conflict."""
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute(
            "UPDATE slots SET status = %s WHERE slot_id = %s AND status = %s",
            (to_status, slot_id, from_status),
        )
        conn.commit()

        if cursor.rowcount == 0:
            cursor.execute("SELECT slot_id FROM slots WHERE slot_id = %s", (slot_id,))
            if cursor.fetchone() is None:
                return error_response(404, "NOT_FOUND", f"Slot {slot_id} not found")
            return error_response(409, conflict_code, conflict_message)

        cursor.execute(
            "SELECT slot_id, doctor_id, slot_date, start_time, status "
            "FROM slots WHERE slot_id = %s",
            (slot_id,),
        )
        return jsonify(serialize_slot(cursor.fetchone())), 200
    finally:
        cursor.close()
        conn.close()


@app.route("/health", methods=["GET"])
def health():
    """Health check endpoint."""
    return jsonify({"service": "doctor", "status": "UP"}), 200


@app.route("/api/doctors", methods=["GET"])
def get_doctors():
    """Return all doctors, optionally filtered by ?specialty=..."""
    specialty = request.args.get("specialty", "").strip()
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        if specialty:
            cursor.execute(
                "SELECT doctor_id, name, specialty, consultation_fee, room "
                "FROM doctors WHERE specialty = %s ORDER BY doctor_id",
                (specialty,),
            )
        else:
            cursor.execute(
                "SELECT doctor_id, name, specialty, consultation_fee, room "
                "FROM doctors ORDER BY doctor_id"
            )
        rows = cursor.fetchall()
        return jsonify([serialize_doctor(row) for row in rows]), 200
    finally:
        cursor.close()
        conn.close()


@app.route("/api/doctors/<int:doctor_id>", methods=["GET"])
def get_doctor(doctor_id):
    """Return a single doctor by ID."""
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute(
            "SELECT doctor_id, name, specialty, consultation_fee, room "
            "FROM doctors WHERE doctor_id = %s",
            (doctor_id,),
        )
        row = cursor.fetchone()
        if row is None:
            return error_response(404, "NOT_FOUND", f"Doctor {doctor_id} not found")
        return jsonify(serialize_doctor(row)), 200
    finally:
        cursor.close()
        conn.close()


@app.route("/api/doctors/<int:doctor_id>/slots", methods=["GET"])
def get_doctor_slots(doctor_id):
    """Return available slots for a doctor, sorted by date and time."""
    date_filter = request.args.get("date", "").strip()
    if date_filter:
        try:
            datetime.strptime(date_filter, "%Y-%m-%d")
        except ValueError:
            return error_response(400, "VALIDATION_ERROR", "date must be in YYYY-MM-DD format")

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute("SELECT doctor_id FROM doctors WHERE doctor_id = %s", (doctor_id,))
        if cursor.fetchone() is None:
            return error_response(404, "NOT_FOUND", f"Doctor {doctor_id} not found")

        if date_filter:
            cursor.execute(
                "SELECT slot_id, doctor_id, slot_date, start_time, status "
                "FROM slots WHERE doctor_id = %s AND status = 'AVAILABLE' AND slot_date = %s "
                "ORDER BY slot_date ASC, start_time ASC",
                (doctor_id, date_filter),
            )
        else:
            cursor.execute(
                "SELECT slot_id, doctor_id, slot_date, start_time, status "
                "FROM slots WHERE doctor_id = %s AND status = 'AVAILABLE' "
                "ORDER BY slot_date ASC, start_time ASC",
                (doctor_id,),
            )
        rows = cursor.fetchall()
        return jsonify([serialize_slot(row) for row in rows]), 200
    finally:
        cursor.close()
        conn.close()


@app.route("/api/slots/<int:slot_id>", methods=["GET"])
def get_slot(slot_id):
    """Return a single slot by ID."""
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute(
            "SELECT slot_id, doctor_id, slot_date, start_time, status "
            "FROM slots WHERE slot_id = %s",
            (slot_id,),
        )
        row = cursor.fetchone()
        if row is None:
            return error_response(404, "NOT_FOUND", f"Slot {slot_id} not found")
        return jsonify(serialize_slot(row)), 200
    finally:
        cursor.close()
        conn.close()


@app.route("/api/slots/<int:slot_id>/reserve", methods=["PUT"])
def reserve_slot(slot_id):
    """Atomically reserve an AVAILABLE slot (BOOKED)."""
    return _transition_slot_status(
        slot_id=slot_id,
        from_status="AVAILABLE",
        to_status="BOOKED",
        conflict_code="SLOT_NOT_AVAILABLE",
        conflict_message=f"Slot {slot_id} is already booked",
    )


@app.route("/api/slots/<int:slot_id>/release", methods=["PUT"])
def release_slot(slot_id):
    """Atomically release a BOOKED slot back to AVAILABLE."""
    return _transition_slot_status(
        slot_id=slot_id,
        from_status="BOOKED",
        to_status="AVAILABLE",
        conflict_code="INVALID_STATUS",
        conflict_message=f"Slot {slot_id} is not booked",
    )


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5002, debug=Config.FLASK_DEBUG)
