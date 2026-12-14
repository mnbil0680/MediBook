import mysql.connector
import requests
from flask import Flask, jsonify, request

from config import Config
from db import (
    get_notification,
    insert_notifications,
    list_notifications_for_appointment,
    list_notifications_for_patient,
)

app = Flask(__name__)
app.config.from_object(Config)

REQUEST_TIMEOUT = 3.0
ALLOWED_NOTIFICATION_TYPES = {
    "CONFIRMED",
    "CANCELLED",
    "COMPLETED",
    "RESCHEDULED",
}


def error_response(status_code, code, message):
    """Return the standard JSON error payload required across all services."""
    return jsonify({"error": {"code": code, "message": message}}), status_code


@app.errorhandler(mysql.connector.Error)
def handle_database_error(_error):
    return error_response(
        503, "SERVICE_UNAVAILABLE", "Notification database is unavailable"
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


def fetch_service(url, service_name, not_found_message):
    """GET another service and translate its failures into the standard envelope."""
    try:
        response = requests.get(url, timeout=REQUEST_TIMEOUT)
    except requests.exceptions.RequestException:
        return None, error_response(
            503, "SERVICE_UNAVAILABLE", f"{service_name} is unavailable"
        )

    if response.status_code == 404:
        return None, error_response(404, "NOT_FOUND", not_found_message)
    if response.status_code != 200:
        return None, error_response(
            503,
            "SERVICE_UNAVAILABLE",
            f"{service_name} returned an unexpected error",
        )
    return response.json(), None


def lookup_appointment(appointment_id):
    """Step 1: get patient_id, doctor_id and slot_id."""
    return fetch_service(
        f"{app.config['APPOINTMENT_SERVICE_URL']}"
        f"/api/appointments/{appointment_id}",
        "Appointment Service",
        f"Appointment {appointment_id} not found",
    )


def invoice_total(appointment_id):
    """Step 4: CONFIRMED notifications include the invoice total from Billing."""
    try:
        response = requests.get(
            f"{app.config['BILLING_SERVICE_URL']}"
            f"/api/billing/invoices/{appointment_id}",
            timeout=REQUEST_TIMEOUT,
        )
    except requests.exceptions.RequestException:
        return None, error_response(
            503, "SERVICE_UNAVAILABLE", "Billing Service is unavailable"
        )

    if response.status_code == 404:
        return None, error_response(
            404,
            "NOT_FOUND",
            f"Invoice for appointment {appointment_id} not found",
        )
    if response.status_code != 200:
        return None, error_response(
            503,
            "SERVICE_UNAVAILABLE",
            "Billing Service returned an unexpected error",
        )
    return response.json().get("total"), None


@app.get("/health")
def health():
    return jsonify({"service": "notification", "status": "UP"}), 200


@app.post("/api/notifications/send")
def send_notification():
    data = request.get_json(silent=True) or {}

    appointment_id = data.get("appointment_id")
    if (
        isinstance(appointment_id, bool)
        or not isinstance(appointment_id, int)
        or appointment_id <= 0
    ):
        return error_response(
            400, "VALIDATION_ERROR", "appointment_id must be a positive integer"
        )

    notification_type = data.get("type")
    if not isinstance(notification_type, str):
        return error_response(
            400, "VALIDATION_ERROR", "type must be a supported notification type"
        )
    notification_type = notification_type.strip().upper()
    if notification_type not in ALLOWED_NOTIFICATION_TYPES:
        return error_response(
            400,
            "VALIDATION_ERROR",
            "type must be CONFIRMED, CANCELLED, COMPLETED, or RESCHEDULED",
        )

    # 1. Appointment: patient_id, doctor_id and slot_id.
    appointment, error = lookup_appointment(appointment_id)
    if error:
        return error

    patient_id = appointment.get("patient_id")
    if (
        isinstance(patient_id, bool)
        or not isinstance(patient_id, int)
        or patient_id <= 0
    ):
        return error_response(
            404, "NOT_FOUND", f"Appointment {appointment_id} has no valid patient"
        )

    doctor_id = appointment.get("doctor_id")
    slot_id = appointment.get("slot_id")
    if not doctor_id or not slot_id:
        return error_response(
            404,
            "NOT_FOUND",
            f"Appointment {appointment_id} has no doctor or slot",
        )

    # 2. Patient: name, email and phone.
    patient, error = fetch_service(
        f"{app.config['PATIENT_SERVICE_URL']}/api/patients/{patient_id}",
        "Patient Service",
        f"Patient {patient_id} not found",
    )
    if error:
        return error

    # 3a. Doctor: name and room.
    doctor, error = fetch_service(
        f"{app.config['DOCTOR_SERVICE_URL']}/api/doctors/{doctor_id}",
        "Doctor Schedule Service",
        f"Doctor {doctor_id} not found",
    )
    if error:
        return error

    # 3b. Doctor & Schedule again: the slot's date and time.
    slot, error = fetch_service(
        f"{app.config['DOCTOR_SERVICE_URL']}/api/slots/{slot_id}",
        "Doctor Schedule Service",
        f"Slot {slot_id} not found",
    )
    if error:
        return error

    # 4. Billing only for CONFIRMED notifications.
    total = None
    if notification_type == "CONFIRMED":
        total, error = invoice_total(appointment_id)
        if error:
            return error

    name = patient.get("name") or "patient"
    email = patient.get("email") or ""
    phone = patient.get("phone") or ""
    doctor_name = doctor.get("name") or "your doctor"
    room = doctor.get("room") or "the clinic"
    slot_date = slot.get("slot_date") or "the scheduled date"
    start_time = slot.get("start_time") or "the scheduled time"
    status_word = notification_type.lower()
    total_text = (
        f"{float(total):.2f} EGP" if isinstance(total, (int, float)) else None
    )

    subject = f"[{Config.CLINIC_NAME}] Appointment #{appointment_id} {status_word}"
    body = (
        f"Dear {name}, your appointment with {doctor_name} is on "
        f"{slot_date} at {start_time}, room {room}."
    )
    if total_text:
        body += f" Amount due: {total_text}."

    sms = (
        f"{Config.CLINIC_NAME}: Appt #{appointment_id} {status_word} "
        f"{slot_date} {start_time}."
    )
    if total_text:
        sms += f" Pay {total_text}."

    # 5. Print the simulated EMAIL and SMS, then insert one row per channel.
    print(f"EMAIL TO: {email}")
    print(f"Subject: {subject}")
    print(f"Body: {body}")
    print(f"SMS TO: {phone} | {sms}", flush=True)

    insert_notifications(
        appointment_id,
        patient_id,
        notification_type,
        {"EMAIL": body, "SMS": sms},
    )
    return jsonify({"logged": 2}), 201


@app.get("/api/notifications/<int:notification_id>")
def read_notification(notification_id):
    notification = get_notification(notification_id)
    if notification is None:
        return error_response(
            404, "NOT_FOUND", f"Notification {notification_id} not found"
        )
    return jsonify(notification), 200


@app.get("/api/notifications/appointment/<int:appointment_id>")
def read_notifications_for_appointment(appointment_id):
    notifications = list_notifications_for_appointment(appointment_id)
    return jsonify(notifications), 200


@app.get("/api/notifications")
def read_notifications_for_patient():
    patient_id = request.args.get("patient_id", "")
    if not patient_id.isdecimal() or int(patient_id) <= 0:
        return error_response(
            400, "VALIDATION_ERROR", "patient_id must be a positive integer"
        )
    notifications = list_notifications_for_patient(int(patient_id))
    return jsonify(notifications), 200


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5005, debug=Config.FLASK_DEBUG)
