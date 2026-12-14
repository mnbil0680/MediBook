from decimal import Decimal, InvalidOperation, ROUND_HALF_UP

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


def money(value):
    if value is None:
        return Decimal("0.00")
    try:
        amount = value if isinstance(value, Decimal) else Decimal(str(value))
        if not amount.is_finite():
            return Decimal("0.00")
        return amount.quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)
    except (InvalidOperation, ValueError, TypeError):
        return Decimal("0.00")


def serialize_insurance_plan(row):
    if row is None:
        return None
    return {
        "plan_code": row["plan_code"],
        "plan_name": row["plan_name"],
        "coverage_percent": float(money(row["coverage_percent"])),
        "max_coverage": float(money(row["max_coverage"])),
    }


def serialize_invoice(row):
    if row is None:
        return None

    created_at = row["created_at"]
    if hasattr(created_at, "isoformat"):
        created_at = created_at.isoformat()

    # Ground rule 2: money is a JSON number (152.00), never the string "152.00".
    return {
        "invoice_id": row["invoice_id"],
        "appointment_id": row["appointment_id"],
        "patient_id": row["patient_id"],
        "consultation_fee": float(money(row["consultation_fee"])),
        "loyalty_discount": float(money(row["loyalty_discount"])),
        "insurance_covered": float(money(row["insurance_covered"])),
        "booking_fee": float(money(row["booking_fee"])),
        "total": float(money(row["total"])),
        "status": row["status"],
        "created_at": created_at,
    }


def get_insurance_plan(plan_code):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute(
            "SELECT plan_code, plan_name, coverage_percent, max_coverage "
            "FROM insurance_plans WHERE plan_code = %s",
            (plan_code,),
        )
        return serialize_insurance_plan(cursor.fetchone())
    finally:
        cursor.close()
        conn.close()


def get_invoice_by_appointment(appointment_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute(
            "SELECT invoice_id, appointment_id, patient_id, consultation_fee, "
            "loyalty_discount, insurance_covered, booking_fee, total, status, created_at "
            "FROM invoices WHERE appointment_id = %s",
            (appointment_id,),
        )
        return serialize_invoice(cursor.fetchone())
    finally:
        cursor.close()
        conn.close()


def create_invoice(invoice):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute("START TRANSACTION")
        cursor.execute(
            "INSERT INTO invoices "
            "(appointment_id, patient_id, consultation_fee, loyalty_discount, "
            "insurance_covered, booking_fee, total, status) "
            "VALUES (%s, %s, %s, %s, %s, %s, %s, 'ISSUED')",
            (
                invoice["appointment_id"],
                invoice["patient_id"],
                str(money(invoice["consultation_fee"])),
                str(money(invoice["loyalty_discount"])),
                str(money(invoice["insurance_covered"])),
                str(money(invoice["booking_fee"])),
                str(money(invoice["total"])),
            ),
        )
        invoice_id = cursor.lastrowid
        cursor.execute(
            "SELECT invoice_id, appointment_id, patient_id, consultation_fee, "
            "loyalty_discount, insurance_covered, booking_fee, total, status, created_at "
            "FROM invoices WHERE invoice_id = %s",
            (invoice_id,),
        )
        created = serialize_invoice(cursor.fetchone())
        conn.commit()
        return created
    except Exception:
        conn.rollback()
        raise
    finally:
        cursor.close()
        conn.close()


def cancel_invoice(appointment_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute("START TRANSACTION")
        cursor.execute(
            "UPDATE invoices SET status = 'CANCELLED' "
            "WHERE appointment_id = %s AND status = 'ISSUED'",
            (appointment_id,),
        )
        if cursor.rowcount == 0:
            conn.rollback()
            return None

        cursor.execute(
            "SELECT invoice_id, appointment_id, patient_id, consultation_fee, "
            "loyalty_discount, insurance_covered, booking_fee, total, status, created_at "
            "FROM invoices WHERE appointment_id = %s",
            (appointment_id,),
        )
        cancelled = serialize_invoice(cursor.fetchone())
        conn.commit()
        return cancelled
    except Exception:
        conn.rollback()
        raise
    finally:
        cursor.close()
        conn.close()
