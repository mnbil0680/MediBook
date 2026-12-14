from decimal import Decimal, ROUND_HALF_UP

import mysql.connector
import requests
from flask import Flask, jsonify, request

from config import Config
from db import (
    cancel_invoice,
    create_invoice,
    get_insurance_plan,
    get_invoice_by_appointment,
    money,
)


app = Flask(__name__)
app.config.from_object(Config)


TWO_PLACES = Decimal("0.01")


class BillingDatabaseError(Exception):
    pass


def error_response(status_code, code, message):
    """Return the standard JSON error payload used across MediBook services."""
    return jsonify({"error": {"code": code, "message": message}}), status_code


def get_upstream(url, service_name):
    try:
        response = requests.get(url, timeout=3.0)
        if response.status_code == 404:
            return None, error_response(404, "NOT_FOUND", f"{service_name} resource not found")
        if response.status_code != 200:
            return None, error_response(
                503,
                "SERVICE_UNAVAILABLE",
                f"{service_name} returned an unexpected error",
            )
        return response.json(), None
    except requests.exceptions.RequestException:
        return None, error_response(
            503,
            "SERVICE_UNAVAILABLE",
            f"{service_name} is unavailable",
        )


def database_operation(operation, *args):
    try:
        return operation(*args), None
    except mysql.connector.IntegrityError:
        return None, error_response(
            409,
            "INVOICE_EXISTS",
            "Invoice conflict detected",
        )
    except mysql.connector.Error:
        return None, error_response(
            503,
            "SERVICE_UNAVAILABLE",
            "Billing database is unavailable",
        )


def valid_positive_ids(payload, required_fields):
    for field in required_fields:
        value = payload.get(field)
        if isinstance(value, bool) or not isinstance(value, int) or value <= 0:
            return False
    return True


def calculate_billing(patient, doctor):
    """Apply the Phase 2 rule exactly as the course document states it.

    1. The 10% loyalty discount is taken off the consultation fee once the
       patient reaches the loyalty threshold (3 completed visits for T = 24).
    2. Insurance covers its percentage of the *discounted* fee, capped at the
       plan's maximum coverage.
    3. The 44.00 booking fee is added last and is never insured.
    """
    consultation_fee = money(doctor["consultation_fee"])

    threshold = max(1, int(Config.LOYALTY_VISIT_THRESHOLD))
    completed_visits = int(patient.get("completed_visits", 0) or 0)
    loyalty_percent = (
        int(Config.LOYALTY_DISCOUNT_PERCENT)
        if completed_visits >= threshold
        else 0
    )
    loyalty_discount = (
        consultation_fee * Decimal(loyalty_percent) / Decimal("100")
    ).quantize(TWO_PLACES, rounding=ROUND_HALF_UP)

    discounted_fee = consultation_fee - loyalty_discount

    insurance_covered = Decimal("0.00")
    plan_code = patient.get("insurance_plan_code")
    if plan_code:
        plan, plan_error = database_operation(
            get_insurance_plan,
            str(plan_code).strip().upper(),
        )
        if plan_error:
            raise BillingDatabaseError("Billing database is unavailable")
        if plan:
            coverage_percent = money(plan["coverage_percent"])
            max_coverage = money(plan["max_coverage"])
            insurance_covered = min(
                discounted_fee * coverage_percent / Decimal("100"),
                max_coverage,
            ).quantize(TWO_PLACES, rounding=ROUND_HALF_UP)

    # Booking fee is fixed by the team number and is never covered by insurance.
    booking_fee = money(Config.BOOKING_FEE)
    total = (
        max(Decimal("0.00"), discounted_fee - insurance_covered) + booking_fee
    ).quantize(TWO_PLACES, rounding=ROUND_HALF_UP)

    # Ground rule 2: money leaves the service as JSON numbers, not strings.
    def number(value):
        return float(value)

    return {
        "consultation_fee": number(consultation_fee),
        "loyalty_discount": number(loyalty_discount),
        "insurance_covered": number(insurance_covered),
        "booking_fee": number(booking_fee),
        "total": number(total),
    }


def fetch_billing_context(patient_id, doctor_id):
    patient, patient_error = get_upstream(
        f"{app.config['PATIENT_SERVICE_URL']}/api/patients/{patient_id}",
        "Patient Service",
    )
    if patient_error:
        return None, None, patient_error

    doctor, doctor_error = get_upstream(
        f"{app.config['DOCTOR_SERVICE_URL']}/api/doctors/{doctor_id}",
        "Doctor Schedule Service",
    )
    if doctor_error:
        return None, None, doctor_error

    return patient, doctor, None


@app.get("/health")
def health():
    return jsonify({"service": "billing", "status": "UP"}), 200


@app.get("/api/billing/plans/<plan_code>")
def get_plan(plan_code):
    plan, database_error = database_operation(
        get_insurance_plan,
        plan_code.strip().upper(),
    )
    if database_error:
        return database_error
    if not plan:
        return error_response(404, "NOT_FOUND", f"Insurance plan '{plan_code}' not found")
    return jsonify(plan), 200


@app.post("/api/billing/quote")
def quote():
    data = request.get_json(silent=True) or {}
    if not valid_positive_ids(data, ("patient_id", "doctor_id")):
        return error_response(
            400,
            "VALIDATION_ERROR",
            "patient_id and doctor_id must be positive integers",
        )

    patient, doctor, context_error = fetch_billing_context(
        data["patient_id"], data["doctor_id"]
    )
    if context_error:
        return context_error

    try:
        billing = calculate_billing(patient, doctor)
    except BillingDatabaseError:
        return error_response(
            503,
            "SERVICE_UNAVAILABLE",
            "Billing database is unavailable",
        )
    return jsonify(billing), 200


@app.post("/api/billing/invoices")
def create_invoice_endpoint():
    data = request.get_json(silent=True) or {}
    required = ("appointment_id", "patient_id", "doctor_id")
    if not valid_positive_ids(data, required):
        return error_response(
            400,
            "VALIDATION_ERROR",
            "appointment_id, patient_id, and doctor_id must be positive integers",
        )

    appointment_id = data["appointment_id"]
    existing, db_error = database_operation(get_invoice_by_appointment, appointment_id)
    if db_error:
        return db_error
    if existing:
        return error_response(
            409,
            "INVOICE_EXISTS",
            f"Invoice for appointment {appointment_id} already exists",
        )

    patient, doctor, context_error = fetch_billing_context(
        data["patient_id"], data["doctor_id"]
    )
    if context_error:
        return context_error

    try:
        billing = calculate_billing(patient, doctor)
    except BillingDatabaseError:
        return error_response(
            503,
            "SERVICE_UNAVAILABLE",
            "Billing database is unavailable",
        )

    invoice_data = {
        "appointment_id": appointment_id,
        "patient_id": data["patient_id"],
        "consultation_fee": billing["consultation_fee"],
        "loyalty_discount": billing["loyalty_discount"],
        "insurance_covered": billing["insurance_covered"],
        "booking_fee": billing["booking_fee"],
        "total": billing["total"],
    }

    invoice, db_error = database_operation(create_invoice, invoice_data)
    if db_error:
        return db_error

    return jsonify(invoice), 201


@app.get("/api/billing/invoices/<int:appointment_id>")
@app.get("/api/billing/invoices/appointment/<int:appointment_id>")
def get_invoice(appointment_id):
    invoice, db_error = database_operation(get_invoice_by_appointment, appointment_id)
    if db_error:
        return db_error
    if not invoice:
        return error_response(
            404,
            "NOT_FOUND",
            f"Invoice for appointment {appointment_id} not found",
        )
    return jsonify(invoice), 200


@app.put("/api/billing/invoices/<int:appointment_id>/cancel")
@app.put("/api/billing/invoices/appointment/<int:appointment_id>/cancel")
def cancel_invoice_endpoint(appointment_id):
    existing, db_error = database_operation(
        get_invoice_by_appointment,
        appointment_id,
    )
    if db_error:
        return db_error
    if not existing:
        return error_response(
            404,
            "NOT_FOUND",
            f"Invoice for appointment {appointment_id} not found",
        )
    if existing["status"] == "CANCELLED":
        return error_response(
            409,
            "INVOICE_ALREADY_CANCELLED",
            f"Invoice for appointment {appointment_id} is already cancelled",
        )

    invoice, db_error = database_operation(cancel_invoice, appointment_id)
    if db_error:
        return db_error

    if not invoice:
        return error_response(
            409,
            "INVOICE_ALREADY_CANCELLED",
            f"Invoice for appointment {appointment_id} is already cancelled",
        )
    return jsonify(invoice), 200


@app.errorhandler(404)
def handle_not_found(_error):
    return error_response(404, "NOT_FOUND", "Endpoint not found")


@app.errorhandler(405)
def handle_method_not_allowed(_error):
    return error_response(405, "METHOD_NOT_ALLOWED", "Method not allowed")


@app.errorhandler(500)
def handle_internal_error(_error):
    return error_response(500, "INTERNAL_ERROR", "An unexpected server error occurred")


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5003, debug=Config.FLASK_DEBUG)
