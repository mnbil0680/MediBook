from datetime import datetime
from flask import Flask, jsonify, request,Response
from db import get_db_connection, serialize_doctor, serialize_slot,serialize_appointment
from config import Config
from db import serialize_doctor,serialize_slot

app = Flask(__name__)
app.config.from_object(Config)
""" prepare the url of other services"""
doctor_service_url = app.config["DOCTOR_SERVICE_URL"]
billing_service_url = app.config["BILLING_SERVICE_URL"]
notification_service_url = app.config["NOTIFICATION_SERVICE_URL"]
patient_service_url = app.config["PATIENT_SERVICE_URL"]



def error_response(status_code, code, message):
    """Return the standard JSON error payload required across all services."""
    return jsonify({"error": {"code": code, "message": message}}), status_code



@app.route("/health", methods=["GET"])
def health():
    """Health check endpoint."""
    return jsonify({"service": "appointment", "status": "UP"}), 200

@app.route("/api/appointments/book",methods=["POST"])
def book_appointment():
    """ get the parms"""
    appointment_id=-1
    patient_id=request.args.get("patient_id", "").strip()
    doctor_id=request.args.get("doctor_id", "").strip()
    slot_id=request.args.get("slot_id", "").strip()
    reason=request.args.get("reason", "").strip()
    doctor_data = None
    slot_data = None
    patient_data = None
    """ get the doctor """
    try:
        response = request.get(f"{doctor_service_url}/api/doctors/{doctor_id}", timeout=3.0)
            
        response.raise_for_status()
        if response.status_code == 404:
            return  error_response(404, "NOT_FOUND", f"the doctor with id: {doctor_id} not found")
        doctor_data = response.json()
    except request.exceptions.RequestException as e:
           return error_response(503,"SERVICE_UNAVAILABLE","Doctor Schedule Service Unavailable")
       
    """ get the slot """
    try:
        response = request.get(f"{doctor_service_url}/api/slots/{slot_id}", timeout=3.0)
            
        response.raise_for_status()
        if response.status_code == 404:
            return  error_response(404, "NOT_FOUND", f"the slot with id: {slot_id} not found")
        slot_data = response.json()
    except request.exceptions.RequestException as e:
            return error_response(503,"SERVICE_UNAVAILABLE","Doctor Schedule Service Unavailable")
        
    """ get the patient """
    try:
       response = request.get(f"{patient_service_url}/api/patients/{patient_id}", timeout=3.0)
            
       response.raise_for_status()
       if response.status_code == 404:
            return  error_response(404, "NOT_FOUND", f"the patient with id: {patient_id} not found")
       patient_data = response.json()
    except request.exceptions.RequestException as e:
               return error_response(503, "SERVICE_UNAVAILABLE","Patient Service Unavailable")
            
    """booking"""
    """book slot"""
    try:
        response = request.put(f"{doctor_service_url}/api/slots/{slot_id}/reserve", timeout=3.0)
                
        response.raise_for_status()
        if response.status_code == 404 :
           return error_response(404, "NOT_FOUND", f"the slot with id: {slot_id} not found")
        if response.status_code == 409 :
           return error_response(409, "SLOT_NOT_AVAILABLE", f"the slot with id: {slot_id} not found")
    except request.exceptions.RequestException as e:
            return error_response(503, "SERVICE_UNAVAILABLE","Doctor Schedule Service Unavailable")
          
    """store appointment"""
    
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute(
                "insert into appointments (patient_id ,doctor_id,slot_id,reason)"
                "values (%s,%s,%s,%s)",
                (patient_id,doctor_id,slot_id,reason),
            )
        
        appointment_id = cursor.lastrowid
        conn.commit()
        
    finally:
        cursor.close()
        conn.close()
    """calculate the invoice"""
    try:
        payload =  {
                            "appointment_id": appointment_id,
                                "patient_id": patient_id,
                                "doctor_id": doctor_id,
                            }
        response = request.post(f"{billing_service_url}/api/billing/invoices",payload, timeout=3.0)
    
        response.raise_for_status()
        if response.status_code==400:
            return error_response(400,"VALIDATION_ERROR","Missing or invalid input")
        if response.status_code==404:
                    return error_response(404,"NOT_FOUND","ID not found ")
        if response.status_code==409:
                    return error_response(409,"VALIDATION_ERROR","Conflict with current state")
        
    except request.exceptions.RequestException as e:
            return error_response(503, "SERVICE_UNAVAILABLE","Billing Service Unavailable")
    """send notification"""
    try:
        payload =  {
                                    "appointment_id": appointment_id,
                                        "type": "CONFIRMED"
                                    }
        response = request.post(f"{notification_service_url}/api/notifications/send",payload, timeout=3.0)
        response.raise_for_status()
        if response.status_code==400:
                    return error_response(400,"VALIDATION_ERROR","Missing or invalid input")
        if response.status_code==404:
                    return error_response(404,"NOT_FOUND","appointment_id not found ")
        if response.status_code==201:
                    appointment={
                  
                    "appointment_id": appointment_id,
                    "status": "CONFIRMED",
                    "doctor": serialize_doctor(doctor_data),
                    "slot": serialize_slot(slot_data),
                    "invoice": calcQuote(patient_id,doctor_id),
                    "notification": "SENT"
                                    }
                    return jsonify(serialize_appointment(appointment)),200
        
        return error_response(503, "SERVICE_UNAVAILABLE","Notification Service down")
            
            
    except request.exceptions.RequestException as e:
                return error_response(503, "SERVICE_UNAVAILABLE","Notification Service Unavailable")

def calcQuote(patient_id ,doctor_id):
    try:
            payload =  {
                            "patient_id": patient_id,
                            "doctor_id": doctor_id
                        }
            response = request.post(f"{billing_service_url}/api/billing/quote",payload, timeout=3.0)
                    
            response.raise_for_status()
            if response.status_code == 404 :
               return error_response(404, "NOT_FOUND", f"Id Not Found")
            if response.status_code == 400 :
              return error_response(400,"VALIDATION_ERROR","Missing or invalid input")
            return response.json()
    except request.exceptions.RequestException as e:
                return error_response(503, "SERVICE_UNAVAILABLE","Doctor Schedule Service Unavailable")
            

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5001, debug=True)