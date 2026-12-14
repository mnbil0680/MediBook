import mysql.connector
import requests
from datetime import datetime

from flask import Flask, jsonify, request

from config import Config
from db import get_db_connection, serialize_appointment

app = Flask(__name__)
app.config.from_object(Config)

REQUEST_TIMEOUT = 3.0


def error_response(status_code, code, message):
    """Return the standard JSON error payload required across all services."""
    return jsonify({"error": {"code": code, "message": message}}), status_code


@app.errorhandler(mysql.connector.Error)
def handle_database_error(_error):
    return error_response(
        503, "SERVICE_UNAVAILABLE", "Appointment database is unavailable"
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


def service_request(method, url, service_name, payload=None):
    """Call another service with the project-wide 3 second timeout."""
    try:
        if method.upper() == "GET":
            response = requests.get(url, timeout=REQUEST_TIMEOUT)
        else:
            response = requests.request(
                method, url, json=payload, timeout=REQUEST_TIMEOUT
            )
        return response, None
    except requests.exceptions.RequestException:
        return None, error_response(
            503, "SERVICE_UNAVAILABLE", f"{service_name} is unavailable"
        )


def fetch_patient(patient_id):
    response, error = service_request(
        "GET",
        f"{app.config['PATIENT_SERVICE_URL']}/api/patients/{patient_id}",
        "Patient Service",
    )
    if error:
        return None, error
    if response.status_code == 404:
        return None, error_response(
            404, "NOT_FOUND", f"Patient {patient_id} not found"
        )
    if response.status_code != 200:
        return None, error_response(
            503, "SERVICE_UNAVAILABLE", "Patient Service returned an unexpected error"
        )
    return response.json(), None


def fetch_doctor(doctor_id):
    response, error = service_request(
        "GET",
        f"{app.config['DOCTOR_SERVICE_URL']}/api/doctors/{doctor_id}",
        "Doctor Schedule Service",
    )
    if error:
        return None, error
    if response.status_code == 404:
        return None, error_response(404, "NOT_FOUND", f"Doctor {doctor_id} not found")
    if response.status_code != 200:
        return None, error_response(
            503,
            "SERVICE_UNAVAILABLE",
            "Doctor Schedule Service returned an unexpected error",
        )
    return response.json(), None


def fetch_slot(slot_id):
    response, error = service_request(
        "GET",
        f"{app.config['DOCTOR_SERVICE_URL']}/api/slots/{slot_id}",
        "Doctor Schedule Service",
    )
    if error:
        return None, error
    if response.status_code == 404:
        return None, error_response(404, "NOT_FOUND", f"Slot {slot_id} not found")
    if response.status_code != 200:
        return None, error_response(
            503,
            "SERVICE_UNAVAILABLE",
            "Doctor Schedule Service returned an unexpected error",
        )
    return response.json(), None


def reserve_slot(slot_id):
    response, error = service_request(
        "PUT",
        f"{app.config['DOCTOR_SERVICE_URL']}/api/slots/{slot_id}/reserve",
        "Doctor Schedule Service",
    )
    if error:
        return None, error
    if response.status_code == 404:
        return None, error_response(404, "NOT_FOUND", f"Slot {slot_id} not found")
    if response.status_code == 409:
        return None, error_response(
            409, "SLOT_NOT_AVAILABLE", f"Slot {slot_id} is already booked"
        )
    if response.status_code != 200:
        return None, error_response(
            503,
            "SERVICE_UNAVAILABLE",
            "Doctor Schedule Service returned an unexpected error",
        )
    return response.json(), None


def release_slot(slot_id):
    """Best-effort compensation: release a slot after a failed booking."""
    try:
        requests.put(
            f"{app.config['DOCTOR_SERVICE_URL']}/api/slots/{slot_id}/release",
            timeout=REQUEST_TIMEOUT,
        )
    except requests.exceptions.RequestException:
        pass


def appointment_with_slot(row, slot_cache=None):
    """Enrich an appointment row with its slot using the Doctor Service API.

    Appointment owns only its own table; slot date/time live in the Doctor &
    Schedule Service, so they must be fetched over HTTP rather than joined.
    """
    appointment = serialize_appointment(row)
    if appointment is None:
        return None, None

    slot_id = appointment["slot_id"]
    slot = slot_cache.get(slot_id) if slot_cache is not None else None
    if slot is None:
        slot, error = fetch_slot(slot_id)
        if error:
            return None, error
        if slot_cache is not None:
            slot_cache[slot_id] = slot

    appointment["slot"] = slot
    appointment["slot_date"] = slot.get("slot_date")
    appointment["start_time"] = slot.get("start_time")
    return appointment, None


def load_appointments(patient_id=None, doctor_id=None, date_filter=None, order="slot"):
    """Load appointments, enrich each with its slot, then filter/sort."""
    clauses = []
    params = []
    if patient_id is not None:
        clauses.append("patient_id = %s")
        params.append(patient_id)
    if doctor_id is not None:
        clauses.append("doctor_id = %s")
        params.append(doctor_id)

    where = f"WHERE {' AND '.join(clauses)} " if clauses else ""
    conn = None
    cursor = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute(
            "SELECT appointment_id, patient_id, doctor_id, slot_id, reason, status, "
            f"created_at, updated_at FROM appointments {where}",
            tuple(params),
        )
        rows = cursor.fetchall()
    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()

    slot_cache = {}
    appointments = []
    for row in rows:
        appointment, error = appointment_with_slot(row, slot_cache)
        if error:
            return None, error
        if date_filter and appointment.get("slot_date") != date_filter:
            continue
        appointments.append(appointment)

    if order == "created":
        appointments.sort(
            key=lambda item: (
                item.get("created_at") or "",
                item.get("appointment_id"),
            ),
            reverse=True,
        )
    else:
        appointments.sort(
            key=lambda item: (
                item.get("slot_date") or "",
                item.get("start_time") or "",
                item.get("appointment_id"),
            )
        )
    return appointments, None


def create_invoice(appointment_id, patient_id, doctor_id):
    response, error = service_request(
        "POST",
        f"{app.config['BILLING_SERVICE_URL']}/api/billing/invoices",
        "Billing Service",
        {
            "appointment_id": appointment_id,
            "patient_id": patient_id,
            "doctor_id": doctor_id,
        },
    )
    if error:
        return None, error
    if response.status_code == 201:
        return response.json(), None
    if response.status_code == 400:
        return None, error_response(
            400, "VALIDATION_ERROR", "Billing rejected the invoice request"
        )
    if response.status_code == 404:
        return None, error_response(
            404, "NOT_FOUND", "Billing could not find the patient or doctor"
        )
    if response.status_code == 409:
        return None, error_response(
            409, "INVOICE_EXISTS", f"Invoice for appointment {appointment_id} already exists"
        )
    return None, error_response(
        503, "SERVICE_UNAVAILABLE", "Billing Service returned an unexpected error"
    )


def send_notification(appointment_id, patient_id, notification_type, message):
    """Notifications are non-critical: a failure must not undo a booking."""
    try:
        response = requests.post(
            f"{app.config['NOTIFICATION_SERVICE_URL']}/api/notifications/send",
            json={
                "appointment_id": appointment_id,
                "patient_id": patient_id,
                "type": notification_type,
                "channel": "EMAIL",
                "message": message,
            },
            timeout=REQUEST_TIMEOUT,
        )
        return "SENT" if response.status_code == 201 else "FAILED"
    except requests.exceptions.RequestException:
        return "FAILED"


def increment_patient_visits(patient_id):
    """Increment completed_visits on the Patient Service (Phase 3, section 6.3)."""
    response, error = service_request(
        "PUT",
        f"{app.config['PATIENT_SERVICE_URL']}/api/patients/{patient_id}/visits",
        "Patient Service",
    )
    if error:
        return None, error
    if response.status_code == 404:
        return None, error_response(
            404, "NOT_FOUND", f"Patient {patient_id} not found"
        )
    if response.status_code != 200:
        return None, error_response(
            503, "SERVICE_UNAVAILABLE", "Patient Service returned an unexpected error"
        )
    return response.json(), None


def transition_appointment(appointment_id, from_status, to_status):
    """Atomically move an appointment between statuses."""
    conn = None
    cursor = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute(
            "UPDATE appointments SET status = %s "
            "WHERE appointment_id = %s AND status = %s",
            (to_status, appointment_id, from_status),
        )
        if cursor.rowcount == 0:
            conn.rollback()
            return False
        conn.commit()
        return True
    except mysql.connector.Error:
        if conn:
            conn.rollback()
        raise
    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()


def mark_appointment_cancelled(appointment_id):
    return transition_appointment(appointment_id, "CONFIRMED", "CANCELLED")


def cancel_invoice(appointment_id):
    try:
        requests.put(
            f"{app.config['BILLING_SERVICE_URL']}"
            f"/api/billing/invoices/{appointment_id}/cancel",
            timeout=REQUEST_TIMEOUT,
        )
    except requests.exceptions.RequestException:
        pass


def valid_positive_ids(payload, fields):
    for field in fields:
        value = payload.get(field)
        if isinstance(value, bool) or not isinstance(value, int) or value <= 0:
            return False
    return True


@app.get("/health")
def health():
    return jsonify({"service": "appointment", "status": "UP"}), 200


@app.post("/api/appointments/book")
def book_appointment():
    data = request.get_json(silent=True) or {}
    if not valid_positive_ids(data, ("patient_id", "doctor_id", "slot_id")):
        return error_response(
            400,
            "VALIDATION_ERROR",
            "patient_id, doctor_id, and slot_id must be positive integers",
        )

    patient_id = data["patient_id"]
    doctor_id = data["doctor_id"]
    slot_id = data["slot_id"]
    reason = data.get("reason")
    if reason is None or not str(reason).strip():
        return error_response(
            400,
            "VALIDATION_ERROR",
            "reason is required",
        )
    reason = str(reason).strip()[:255]

    patient, error = fetch_patient(patient_id)
    if error:
        return error

    doctor, error = fetch_doctor(doctor_id)
    if error:
        return error

    slot, error = fetch_slot(slot_id)
    if error:
        return error
    if slot["doctor_id"] != doctor_id:
        return error_response(
            400, "INVALID_SLOT", "The selected slot does not belong to this doctor"
        )
    if slot["status"] != "AVAILABLE":
        return error_response(
            409, "SLOT_NOT_AVAILABLE", f"Slot {slot_id} is already booked"
        )

    reserved_slot, error = reserve_slot(slot_id)
    if error:
        return error

    appointment_id = None
    conn = None
    cursor = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute(
            "INSERT INTO appointments (patient_id, doctor_id, slot_id, reason) "
            "VALUES (%s, %s, %s, %s)",
            (patient_id, doctor_id, slot_id, reason),
        )
        appointment_id = cursor.lastrowid
        conn.commit()
    except mysql.connector.Error:
        if conn:
            conn.rollback()
        release_slot(slot_id)
        return error_response(
            503, "SERVICE_UNAVAILABLE", "Appointment database is unavailable"
        )
    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()

    invoice, error = create_invoice(appointment_id, patient_id, doctor_id)
    if error:
        mark_appointment_cancelled(appointment_id)
        release_slot(slot_id)
        return error

    message = (
        f"Hello {patient['name']}, appointment {appointment_id} with "
        f"{doctor['name']} on {reserved_slot['slot_date']} at "
        f"{reserved_slot['start_time']} is CONFIRMED."
    )
    notification_status = send_notification(
        appointment_id, patient_id, "CONFIRMED", message
    )

    return jsonify(
        {
            "appointment_id": appointment_id,
            "patient_id": patient_id,
            "doctor_id": doctor_id,
            "slot_id": slot_id,
            "reason": reason,
            "status": "CONFIRMED",
            "doctor": doctor,
            "slot": reserved_slot,
            "invoice": invoice,
            "notification": notification_status,
        }
    ), 201


@app.get("/api/appointments")
def list_appointments():
    """List appointments by patient and/or doctor and date (sections 5.4, F1)."""
    patient_raw = request.args.get("patient_id", "").strip()
    doctor_raw = request.args.get("doctor_id", "").strip()
    date_filter = request.args.get("date", "").strip()

    def positive(raw, name):
        try:
            value = int(raw)
        except (TypeError, ValueError):
            return None, error_response(
                400, "VALIDATION_ERROR", f"{name} must be a positive integer"
            )
        if value <= 0:
            return None, error_response(
                400, "VALIDATION_ERROR", f"{name} must be a positive integer"
            )
        return value, None

    if not patient_raw and not doctor_raw:
        return error_response(
            400,
            "VALIDATION_ERROR",
            "patient_id or doctor_id is required",
        )

    patient_id = None
    doctor_id = None
    if patient_raw:
        patient_id, error = positive(patient_raw, "patient_id")
        if error:
            return error
    if doctor_raw:
        doctor_id, error = positive(doctor_raw, "doctor_id")
        if error:
            return error
    if date_filter:
        try:
            datetime.strptime(date_filter, "%Y-%m-%d")
        except ValueError:
            return error_response(
                400, "VALIDATION_ERROR", "date must be in YYYY-MM-DD format"
            )

    # The course specifies a patient's history newest first; the F1 doctor/day
    # view is chronological by slot.
    history_order = "created" if patient_id is not None and doctor_id is None else "slot"
    appointments, error = load_appointments(
        patient_id=patient_id,
        doctor_id=doctor_id,
        date_filter=date_filter or None,
        order=history_order,
    )
    if error:
        return error
    return jsonify(appointments), 200


@app.get("/api/appointments/<int:appointment_id>")
def get_appointment(appointment_id):
    conn = None
    cursor = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute(
            "SELECT appointment_id, patient_id, doctor_id, slot_id, reason, status, "
            "created_at, updated_at FROM appointments WHERE appointment_id = %s",
            (appointment_id,),
        )
        row = cursor.fetchone()
    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()

    if row is None:
        return error_response(
            404, "NOT_FOUND", f"Appointment {appointment_id} not found"
        )

    appointment, error = appointment_with_slot(row)
    if error:
        return error
    return jsonify(appointment), 200


@app.put("/api/appointments/<int:appointment_id>/complete")
def complete_appointment(appointment_id):
    """Mark a CONFIRMED visit COMPLETED, grow loyalty, then notify (section 6.3)."""
    conn = None
    cursor = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute(
            "SELECT appointment_id, patient_id, doctor_id, slot_id, reason, status, "
            "created_at, updated_at FROM appointments WHERE appointment_id = %s",
            (appointment_id,),
        )
        appointment = cursor.fetchone()
    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()

    if appointment is None:
        return error_response(
            404, "NOT_FOUND", f"Appointment {appointment_id} not found"
        )
    if appointment["status"] != "CONFIRMED":
        return error_response(
            409,
            "INVALID_STATUS",
            f"Appointment {appointment_id} cannot be completed from status "
            f"{appointment['status']}",
        )

    if not transition_appointment(appointment_id, "CONFIRMED", "COMPLETED"):
        return error_response(
            409,
            "INVALID_STATUS",
            f"Appointment {appointment_id} is no longer confirmed",
        )

    patient_update, error = increment_patient_visits(appointment["patient_id"])
    if error:
        return error

    message = (
        f"Appointment {appointment_id} for {appointment['reason']} has been COMPLETED."
    )
    notification_status = send_notification(
        appointment_id, appointment["patient_id"], "COMPLETED", message
    )

    completed = serialize_appointment(appointment)
    completed["status"] = "COMPLETED"
    completed["completed_visits"] = patient_update["completed_visits"]
    completed["notification"] = notification_status
    return jsonify(completed), 200


@app.put("/api/appointments/<int:appointment_id>/reschedule")
def reschedule_appointment(appointment_id):
    """Move a CONFIRMED appointment to another AVAILABLE slot (F2 bonus)."""
    data = request.get_json(silent=True) or {}
    new_slot_id = data.get("new_slot_id", data.get("slot_id"))
    if (
        isinstance(new_slot_id, bool)
        or not isinstance(new_slot_id, int)
        or new_slot_id <= 0
    ):
        return error_response(
            400, "VALIDATION_ERROR", "new_slot_id must be a positive integer"
        )

    conn = None
    cursor = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute(
            "SELECT appointment_id, patient_id, doctor_id, slot_id, reason, status, "
            "created_at, updated_at FROM appointments WHERE appointment_id = %s",
            (appointment_id,),
        )
        appointment = cursor.fetchone()
    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()

    if appointment is None:
        return error_response(
            404, "NOT_FOUND", f"Appointment {appointment_id} not found"
        )
    if appointment["status"] != "CONFIRMED":
        return error_response(
            409,
            "INVALID_STATUS",
            f"Appointment {appointment_id} cannot be rescheduled from status "
            f"{appointment['status']}",
        )

    new_slot, error = fetch_slot(new_slot_id)
    if error:
        return error
    if new_slot["doctor_id"] != appointment["doctor_id"]:
        return error_response(
            400,
            "INVALID_SLOT",
            "The new slot does not belong to the appointment's doctor",
        )
    if new_slot["status"] != "AVAILABLE":
        return error_response(
            409, "SLOT_NOT_AVAILABLE", f"Slot {new_slot_id} is already booked"
        )

    if new_slot_id == appointment["slot_id"]:
        return error_response(
            409, "SAME_SLOT", "The appointment already uses this slot"
        )

    reserved_slot, error = reserve_slot(new_slot_id)
    if error:
        return error

    # Section 5.6 order: reserve the new slot, release the old one, then update.
    release_slot(appointment["slot_id"])

    conn = None
    cursor = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute(
            "UPDATE appointments SET slot_id = %s "
            "WHERE appointment_id = %s AND status = 'CONFIRMED'",
            (new_slot_id, appointment_id),
        )
        if cursor.rowcount == 0:
            conn.rollback()
            release_slot(new_slot_id)
            return error_response(
                409,
                "INVALID_STATUS",
                f"Appointment {appointment_id} is no longer confirmed",
            )
        conn.commit()
    except mysql.connector.Error:
        if conn:
            conn.rollback()
        release_slot(new_slot_id)
        # The appointment still points at the old slot; put it back so the
        # failed reschedule does not leave a CONFIRMED appointment with an
        # AVAILABLE slot.
        reserve_slot(appointment["slot_id"])
        return error_response(
            503, "SERVICE_UNAVAILABLE", "Appointment database is unavailable"
        )
    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()

    message = (
        f"Appointment {appointment_id} has been RESCHEDULED to "
        f"{reserved_slot['slot_date']} at {reserved_slot['start_time']}."
    )
    notification_status = send_notification(
        appointment_id, appointment["patient_id"], "RESCHEDULED", message
    )

    rescheduled = serialize_appointment(appointment)
    rescheduled["slot_id"] = new_slot_id
    rescheduled["slot"] = reserved_slot
    rescheduled["notification"] = notification_status
    return jsonify(rescheduled), 200


@app.get("/api/patients/<int:patient_id>/appointments")
def list_patient_appointments(patient_id):
    appointments, error = load_appointments(patient_id=patient_id, order="created")
    if error:
        return error
    return jsonify(appointments), 200


@app.put("/api/appointments/<int:appointment_id>/cancel")
def cancel_appointment(appointment_id):
    conn = None
    cursor = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute(
            "SELECT appointment_id, patient_id, doctor_id, slot_id, reason, status, "
            "created_at, updated_at FROM appointments WHERE appointment_id = %s",
            (appointment_id,),
        )
        appointment = cursor.fetchone()
    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()

    if appointment is None:
        return error_response(
            404, "NOT_FOUND", f"Appointment {appointment_id} not found"
        )
    if appointment["status"] != "CONFIRMED":
        return error_response(
            409,
            "INVALID_STATUS",
            f"Appointment {appointment_id} cannot be cancelled from status "
            f"{appointment['status']}",
        )

    if not mark_appointment_cancelled(appointment_id):
        return error_response(
            409, "INVALID_STATUS", f"Appointment {appointment_id} is no longer confirmed"
        )

    release_slot(appointment["slot_id"])
    cancel_invoice(appointment_id)

    message = (
        f"Appointment {appointment_id} for {appointment['reason']} has been CANCELLED."
    )
    notification_status = send_notification(
        appointment_id, appointment["patient_id"], "CANCELLED", message
    )

    cancelled = serialize_appointment(appointment)
    cancelled["status"] = "CANCELLED"
    cancelled["notification"] = notification_status
    return jsonify(cancelled), 200


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5001, debug=Config.FLASK_DEBUG)
