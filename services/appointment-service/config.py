import os


# ---------------------------------------------------------------------------
# Team parameters (single source of truth for T = 24)
# ---------------------------------------------------------------------------
TEAM_NUMBER = int(os.getenv("TEAM_NUMBER", "24"))
CLINIC_NAME = f"MediBook-{TEAM_NUMBER}"
BOOKING_FEE = 20 + TEAM_NUMBER
LOYALTY_VISIT_THRESHOLD = 3 + (TEAM_NUMBER % 3)
LOYALTY_DISCOUNT_PERCENT = 10


class Config:
    TEAM_NUMBER = TEAM_NUMBER
    CLINIC_NAME = CLINIC_NAME
    BOOKING_FEE = BOOKING_FEE
    LOYALTY_VISIT_THRESHOLD = LOYALTY_VISIT_THRESHOLD
    LOYALTY_DISCOUNT_PERCENT = LOYALTY_DISCOUNT_PERCENT

    DB_HOST = os.getenv("DB_HOST", "localhost")
    DB_PORT = int(os.getenv("DB_PORT", "3306"))
    DB_USER = os.getenv("DB_USER", "clinic_user")
    DB_PASSWORD = os.getenv("DB_PASSWORD", "clinic_pass")
    DB_NAME = os.getenv("DB_NAME", "clinic_system")

    DOCTOR_SERVICE_URL = os.getenv("DOCTOR_SERVICE_URL", "http://localhost:5002")
    BILLING_SERVICE_URL = os.getenv("BILLING_SERVICE_URL", "http://localhost:5003")
    PATIENT_SERVICE_URL = os.getenv("PATIENT_SERVICE_URL", "http://localhost:5004")
    NOTIFICATION_SERVICE_URL = os.getenv(
        "NOTIFICATION_SERVICE_URL", "http://localhost:5005"
    )

    FLASK_DEBUG = os.getenv("FLASK_DEBUG", "0") == "1"
