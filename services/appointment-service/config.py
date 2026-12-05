import os

class Config:
    DOCTOR_SERVICE_URL = os.getenv("DOCTOR_SERVICE_URL", "http://localhost:5002")
    BILLING_SERVICE_URL = os.getenv("BILLING_SERVICE_URL", "http://localhost:5003")
    NOTIFICATION_SERVICE_URL = os.getenv("NOTIFICATION_SERVICE_URL", "http://localhost:5005")
    PATIENT_SERVICE_URL = os.getenv("NOTIFICATION_SERVICE_URL", "http://localhost:5004")
    
   