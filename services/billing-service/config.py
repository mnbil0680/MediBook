import os


class Config:
    DB_HOST = os.getenv("DB_HOST", "localhost")
    DB_PORT = int(os.getenv("DB_PORT", "3306"))
    DB_USER = os.getenv("DB_USER", "clinic_user")
    DB_PASSWORD = os.getenv("DB_PASSWORD", "clinic_pass")
    DB_NAME = os.getenv("DB_NAME", "clinic_system")

    DOCTOR_SERVICE_URL = os.getenv("DOCTOR_SERVICE_URL", "http://localhost:5002")
    PATIENT_SERVICE_URL = os.getenv("PATIENT_SERVICE_URL", "http://localhost:5004")
