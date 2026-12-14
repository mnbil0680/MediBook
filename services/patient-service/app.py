import re

import mysql.connector
import requests
from flask import Flask, jsonify, request
from werkzeug.security import check_password_hash, generate_password_hash

from config import Config
from db import get_db_connection

app = Flask(__name__)
app.config.from_object(Config)


def error_response(status_code: int, code: str, message: str):
    return jsonify({"error": {"code": code, "message": message}}), status_code


@app.errorhandler(mysql.connector.Error)
def handle_database_error(_error):
    return error_response(
        503, "SERVICE_UNAVAILABLE", "Patient database is unavailable"
    )


@app.errorhandler(404)
def handle_not_found(_err):
    return error_response(404, "NOT_FOUND", "Endpoint not found")


@app.errorhandler(405)
def handle_method_not_allowed(_err):
    return error_response(405, "METHOD_NOT_ALLOWED", "Method not allowed")


@app.errorhandler(500)
def handle_internal_error(_err):
    return error_response(500, "INTERNAL_ERROR", "An unexpected server error occurred")


# health check
@app.get("/health")
def health():
    return jsonify({"service": "patient", "status": "UP"}), 200


# register patient
@app.post("/api/patients/register")
def register_patient():
    data = request.get_json(silent=True) or {}

    name = data.get("name")
    email = data.get("email")
    phone = data.get("phone")
    password = data.get("password")
    insurance_plan_code = data.get("insurance_plan_code")

    if not isinstance(name, str) or not name.strip():
        return error_response(400, "VALIDATION_ERROR", "Name is required")

    if not isinstance(email, str) or "@" not in email.strip():
        return error_response(400, "VALIDATION_ERROR", "Valid email containing '@' is required")

    if not isinstance(phone, str) or not re.fullmatch(r"01\d{9}", phone.strip()):
        return error_response(400, "VALIDATION_ERROR", "Phone must be 11 digits starting with 01")

    if not isinstance(password, str) or len(password) < 6:
        return error_response(400, "VALIDATION_ERROR", "Password must be at least 6 characters")

    clean_name = name.strip()
    clean_email = email.strip().lower()
    clean_phone = phone.strip()

    # Validate optional insurance plan via Billing Service (port 5003)
    clean_plan = None
    if insurance_plan_code is not None and str(insurance_plan_code).strip() != "":
        clean_plan = str(insurance_plan_code).strip().upper()
        try:
            resp = requests.get(
                f"{app.config['BILLING_SERVICE_URL']}/api/billing/plans/{clean_plan}",
                timeout=3,
            )
            if resp.status_code == 404:
                return error_response(
                    400, "VALIDATION_ERROR", f"Insurance plan '{clean_plan}' not found"
                )
            if resp.status_code != 200:
                return error_response(
                    503, "SERVICE_UNAVAILABLE", "Billing service returned an unexpected error"
                )
        except requests.exceptions.RequestException:
            return error_response(
                503, "SERVICE_UNAVAILABLE", "Billing service is unavailable"
            )

    password_hash = generate_password_hash(password)

    conn = None
    cursor = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)

        cursor.execute("SELECT patient_id FROM patients WHERE email = %s", (clean_email,))
        if cursor.fetchone():
            return error_response(409, "EMAIL_EXISTS", "Email is already registered")

        cursor.execute(
            """
            INSERT INTO patients (name, email, phone, password_hash, insurance_plan_code)
            VALUES (%s, %s, %s, %s, %s)
            """,
            (clean_name, clean_email, clean_phone, password_hash, clean_plan),
        )
        conn.commit()
        new_id = cursor.lastrowid

        return jsonify({
            "patient_id": new_id,
            "name": clean_name,
            "email": clean_email,
            "phone": clean_phone,
            "insurance_plan_code": clean_plan,
            "completed_visits": 0,
        }), 201

    except mysql.connector.IntegrityError:
        if conn:
            conn.rollback()
        return error_response(409, "EMAIL_EXISTS", "Email is already registered")
    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()


# login patient
@app.post("/api/patients/login")
def login_patient():
    data = request.get_json(silent=True) or {}
    email = data.get("email")
    password = data.get("password")

    if not isinstance(email, str) or not email.strip() or not isinstance(password, str) or not password:
        return error_response(400, "VALIDATION_ERROR", "Email and password are required")

    clean_email = email.strip().lower()

    conn = None
    cursor = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)

        cursor.execute(
            "SELECT patient_id, name, password_hash FROM patients WHERE email = %s",
            (clean_email,),
        )
        patient = cursor.fetchone()

        if not patient or not check_password_hash(patient["password_hash"], password):
            return error_response(401, "INVALID_CREDENTIALS", "Invalid email or password")

        return jsonify({
            "patient_id": patient["patient_id"],
            "name": patient["name"],
        }), 200
    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()


# get patient's profile
@app.get("/api/patients/<int:patient_id>")
def get_patient(patient_id: int):
    conn = None
    cursor = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)

        cursor.execute(
            """
            SELECT patient_id, name, email, phone, insurance_plan_code, completed_visits
            FROM patients
            WHERE patient_id = %s
            """,
            (patient_id,),
        )
        patient = cursor.fetchone()

        if not patient:
            return error_response(404, "NOT_FOUND", f"Patient {patient_id} not found")

        return jsonify(patient), 200
    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()


# increment completed visits
@app.put("/api/patients/<int:patient_id>/visits")
def increment_visits(patient_id: int):
    conn = None
    cursor = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)

        cursor.execute(
            "UPDATE patients SET completed_visits = completed_visits + 1 WHERE patient_id = %s",
            (patient_id,),
        )
        if cursor.rowcount == 0:
            return error_response(404, "NOT_FOUND", f"Patient {patient_id} not found")

        conn.commit()
        cursor.execute(
            "SELECT patient_id, completed_visits FROM patients WHERE patient_id = %s",
            (patient_id,),
        )
        updated_patient = cursor.fetchone()

        return jsonify(updated_patient), 200
    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()


@app.get("/api/patients/<int:patient_id>/appointments")
def get_patient_appointments(patient_id: int):
    """Return a patient's appointments via the Appointment Service.

    The course document names this path on the Patient Service (section 5.4),
    while the Appointment Service owns the appointments table.
    """
    conn = None
    cursor = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute(
            "SELECT patient_id FROM patients WHERE patient_id = %s", (patient_id,)
        )
        if cursor.fetchone() is None:
            return error_response(
                404, "NOT_FOUND", f"Patient {patient_id} not found"
            )
    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()

    try:
        response = requests.get(
            f"{app.config['APPOINTMENT_SERVICE_URL']}"
            f"/api/patients/{patient_id}/appointments",
            timeout=3,
        )
    except requests.exceptions.RequestException:
        return error_response(
            503, "SERVICE_UNAVAILABLE", "Appointment Service is unavailable"
        )

    if response.status_code != 200:
        return error_response(
            503,
            "SERVICE_UNAVAILABLE",
            "Appointment Service returned an unexpected error",
        )
    return jsonify(response.json()), 200


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5004, debug=Config.FLASK_DEBUG)