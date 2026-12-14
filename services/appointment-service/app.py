import requests
from flask import Flask, jsonify, request
from db import get_db_connection,serialize_appointment,serialize_doctor,serialize_slot
from config import Config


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

def get_doctor(doctor_id):
        try:
              response = requests.get(f"{doctor_service_url}/api/doctors/{doctor_id}", timeout=3.0)
                  
              if response.status_code == 404:
                  return None, error_response(404, "NOT_FOUND", f"the doctor with id: {doctor_id} not found")
              response.raise_for_status()
              
        except requests.exceptions.RequestException as e:
                 return None,error_response(503,"SERVICE_UNAVAILABLE","Doctor Schedule Service Unavailable")
        return response.json(),None

def get_slot(slot_id,doctor_id):
    try:
              response = requests.get(f"{doctor_service_url}/api/slots/{slot_id}", timeout=3.0)
                  
              if response.status_code == 404:
                  return None, error_response(404, "NOT_FOUND", f"the slot with id: {slot_id} not found")
              response.raise_for_status()
              slot_data = response.json()
              if slot_data["doctor_id"] != doctor_id:
                  return None, error_response(
                  400,
                  "INVALID_SLOT",
                  "The selected slot does not belong to this doctor"
                                      )
    except requests.exceptions.RequestException as e:
                  return None, error_response(503,"SERVICE_UNAVAILABLE","Doctor Schedule Service Unavailable")
    return response.json(),None    

def get_invoice(appointment_id):
    try:
              response = requests.get(f"{billing_service_url}/api/billing/invoices/{appointment_id}", timeout=3.0)
                  
              if response.status_code == 404:
                  return None, error_response(404, "NOT_FOUND", f"the appointment with id: {appointment_id} not found")
              response.raise_for_status()
              
                        
    except requests.exceptions.RequestException as e:
                  return None, error_response(503,"SERVICE_UNAVAILABLE","Billing Service Unavailable")
    return response.json(),None    

def increase_visits(patient_id):
    try:
                     response = requests.put(f"{patient_service_url}/api/patients/{patient_id}/visits", timeout=3.0)
                         
                     if response.status_code == 404:
                         return None, error_response(404, "NOT_FOUND", f"the patient with id: {patient_id} not found")
                     response.raise_for_status()
                     
                               
    except requests.exceptions.RequestException as e:
                         return None, error_response(503,"SERVICE_UNAVAILABLE","Patient Service Unavailable")
    return response.json(),None

@app.route("/health", methods=["GET"])
def health():
    """Health check endpoint."""
    return jsonify({"service": "appointment", "status": "UP"}), 200

@app.route("/api/appointments/book",methods=["POST"])
def book_appointment():
    """ get the parms"""
    appointment_id=-1
    data = request.get_json(silent=True) or {}
    patient_id = data.get("patient_id")
    doctor_id = data.get("doctor_id")
    slot_id = data.get("slot_id")
    reason = data.get("reason")
    doctor_data = None
    slot_data = None
    
    
    if any(value is None for value in [
    patient_id, doctor_id, slot_id, reason
         ]):
        return error_response(
        400,
        "VALIDATION_ERROR",
        "All fields are required"
        )
    if any(value <0 for value in [
        patient_id, doctor_id, slot_id
             ]):
            return error_response(
            400,
            "VALIDATION_ERROR",
            "All Ids must be positive"
            )
    
    """ get the doctor """
    doctor_data,err=get_doctor(doctor_id)
    if err:
          return err;   
    """ get the slot """
    slot_data,err=get_slot(slot_id,doctor_id)
    if err:
          return err;   
        
    """booking"""
    """book slot"""
    try:
        response = requests.put(f"{doctor_service_url}/api/slots/{slot_id}/reserve", timeout=3.0)
                
        if response.status_code == 404 :
           return error_response(404, "NOT_FOUND", f"the slot with id: {slot_id} not found")
        if response.status_code == 409 :
           return error_response(409, "SLOT_NOT_AVAILABLE", f"the slot with id: {slot_id} not found")
        response.raise_for_status()
    except requests.exceptions.RequestException as e:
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
        response = requests.post(f"{billing_service_url}/api/billing/invoices",json=payload, timeout=3.0)

        if(response.status_code in (400 ,404 ,409)):
            update_appointment_status(status='CANCELLED',appointment_id=appointment_id)
            releaseSlot(slot_id=slot_id)
            
        if response.status_code==400:
            return error_response(400,"VALIDATION_ERROR","Missing or invalid input")
        if response.status_code==404:
                    return error_response(404,"NOT_FOUND","ID not found ")
        if response.status_code==409:
                    return error_response(409,"VALIDATION_ERROR","Conflict with current state")
        response.raise_for_status()  
        invoice_data = response.json()

    except requests.exceptions.RequestException as e:
            update_appointment_status(status='CANCELLED',appointment_id=appointment_id)
            releaseSlot(slot_id=slot_id)
            return error_response(503, "SERVICE_UNAVAILABLE","Billing Service Unavailable")
    
    """send notification"""
    notification_status = "SENT"
    try:
        payload =  {
                                    "appointment_id": appointment_id,
                                        "type": "CONFIRMED"
                                    }
        response = requests.post(f"{notification_service_url}/api/notifications/send",json= payload, timeout=3.0)
        
        
        response.raise_for_status()
    except requests.exceptions.RequestException as e:
          notification_status = "FAILED"
    

    appointment={
                  
                    "appointment_id": appointment_id,
                    "status": "CONFIRMED",
                    "doctor": doctor_data,
                    "slot": slot_data,
                    "invoice":  {
                                    "total": invoice_data["total"],
                                    "insurance_covered": invoice_data["insurance_covered"],
                                    "booking_fee": invoice_data["booking_fee"]
                                },
                    "notification": notification_status
                                    }
    return jsonify(appointment),201
        
            


def calcQuote(patient_id ,doctor_id):
    try:
            payload =  {
                            "patient_id": patient_id,
                            "doctor_id": doctor_id
                        }
            response = requests.post(f"{billing_service_url}/api/billing/quote",json= payload, timeout=3.0)
                    
            if response.status_code == 404 :
               return error_response(404, "NOT_FOUND", f"Id Not Found")
            if response.status_code == 400 :
              return error_response(400,"VALIDATION_ERROR","Missing or invalid input")
            response.raise_for_status()
            return response.json()
    except requests.exceptions.RequestException as e:
                return error_response(503, "SERVICE_UNAVAILABLE","Doctor Schedule Service Unavailable")

def get_patient(patient_id):
    """Fetch patient details from Patient Service. Returns (data, error)."""
    try:
        response = requests.get(f"{patient_service_url}/api/patients/{patient_id}", timeout=3.0)
        if response.status_code == 404:
            return None, error_response(404, "NOT_FOUND", f"Patient with id {patient_id} not found")
        response.raise_for_status()
        return response.json(), None
    except requests.exceptions.RequestException:
        return None, error_response(503, "SERVICE_UNAVAILABLE", "Patient Service Unavailable")


@app.route("/api/appointments", methods=["GET"])
def get_patient_appointments():
    patient_id = request.args.get("patient_id", type=int)
    if not patient_id:
        return error_response(400, "VALIDATION_ERROR", "patient_id query parameter is required")
    if patient_id <0 :
                return error_response(
                400,
                "VALIDATION_ERROR",
                "Id must be positive"
                )
    _, err = get_patient(patient_id)
    if err:
        return err

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute(
            "SELECT patient_id, appointment_id, doctor_id, slot_id, reason, status, created_at, updated_at "
            "FROM appointments WHERE patient_id = %s ORDER BY created_at DESC",
            (patient_id,),
        )
        rows = cursor.fetchall()
        return jsonify([serialize_appointment(row) for row in rows]), 200
    finally:
        cursor.close()
        conn.close()
def fetch_appointment_by_id(appointment_id):
    """Fetch a single appointment row from the DB. Returns (row, error_response)."""
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute(
            "SELECT appointment_id, patient_id, doctor_id, slot_id, reason, status, created_at, updated_at "
            "FROM appointments WHERE appointment_id = %s",
            (appointment_id,),
        )
        row = cursor.fetchone()
        if row is None:
            return None, error_response(404, "NOT_FOUND", f"Appointment {appointment_id} not found")
        return row, None
    finally:
        cursor.close()
        conn.close()
@app.route("/api/appointments/<int:appointment_id>", methods=["GET"])
def get_appointment(appointment_id):
    appointment, err = fetch_appointment_by_id(appointment_id)
    if err:
        return err
    return jsonify(serialize_appointment(appointment)), 200



@app.route("/api/appointments/<int:appointment_id>/complete", methods=["PUT"])
def complete_appointment(appointment_id):
    appointment, err = fetch_appointment_by_id(appointment_id)
    if err:
        return err
    
    if appointment["status"]!='CONFIRMED':
          return error_response(409,"VALIDATION_ERROR","Conflict with current state")
    
    _,err=increase_visits(appointment["patient_id"])
    if err:
        return err;   
   
    update_appointment_status('COMPLETED',appointment_id)
    
    doctor_data,err=get_doctor(appointment["doctor_id"])
    if err:
              return err;   
    slot_data,err=get_slot(appointment["slot_id"],appointment["doctor_id"])
    if err:
                return err;   
    
    invoice_data,err=get_invoice(appointment["appointment_id"])
    if err:
                return err;   
            
   
    notification_status = "SENT"
    try:
            payload =  {
                                        "appointment_id": appointment_id,
                                            "type": "COMPLETED"
                                        }
            response = requests.post(f"{notification_service_url}/api/notifications/send",json= payload, timeout=3.0)
            
            response.raise_for_status()
    except requests.exceptions.RequestException as e:
              notification_status = "FAILED"

    
    appointment_response={
                      
                        "appointment_id": appointment_id,
                        "status": 'COMPLETED',
                        "doctor": doctor_data,
                        "slot": slot_data,
                        "invoice":  {
                                        "total": invoice_data["total"],
                                        "insurance_covered": invoice_data["insurance_covered"],
                                        "booking_fee": invoice_data["booking_fee"]
                                    },
                        "notification": notification_status
                                        }
    return jsonify(appointment_response),200


def releaseSlot(slot_id):
      try:
              response = requests.put(f"{doctor_service_url}/api/slots/{slot_id}/release", timeout=3.0)
                      
              if response.status_code == 404 :
                 return error_response(404, "NOT_FOUND", f"the slot with id: {slot_id} not found")
              if response.status_code == 409 :
                 return error_response(409, "SLOT_NOT_AVAILABLE", f"the slot with id: {slot_id} not found")
              response.raise_for_status()
              if response.status_code==200:
                    return response.json()
      except requests.exceptions.RequestException as e:
                  return error_response(503, "SERVICE_UNAVAILABLE","Doctor Schedule Service Unavailable")
                
def update_appointment_status(status,appointment_id):
        try:
                conn = get_db_connection()
                cursor = conn.cursor(dictionary=True)
                cursor.execute(
                        "update appointments set status=%s where appointment_id=%s"
                        ,
                        (status,appointment_id),
                    )
               
                conn.commit()
                
        finally:
                cursor.close()
                conn.close()
            

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5001, debug=True)