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


def lookup_appointment(appointment_id):
    """Fallback used when the caller does not send patient_id."""
    try:
        response = requests.get(
            f"{app.config['APPOINTMENT_SERVICE_URL']}"
            f"/api/appointments/{appointment_id}",
            timeout=REQUEST_TIMEOUT,
        )
    except requests.exceptions.RequestException:
        return None, error_response(
            503, "SERVICE_UNAVAILABLE", "Appointment Service is unavailable"
        )

    if response.status_code == 404:
        return None, error_response(
            404, "NOT_FOUND", f"Appointment {appointment_id} not found"
        )
    if response.status_code != 200:
        return None, error_response(
            503,
            "SERVICE_UNAVAILABLE",
            "Appointment Service returned an unexpected error",
        )
    return response.json(), None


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

    message = (
        f"{Config.CLINIC_NAME}: appointment {appointment_id} "
        f"is {notification_type.lower()}."
    )
    insert_notifications(
        appointment_id,
        patient_id,
        notification_type,
        {"EMAIL": message, "SMS": message},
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
