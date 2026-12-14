package com.clinic.client;

import com.clinic.model.Patient;

import java.util.HashMap;
import java.util.Map;

/**
 * REST client for Phase 1 Patient Service (:5004) operations:
 * registration, login, and profile retrieval.
 */
public class PatientClient {

    /**
     * Registers a new patient via POST /api/patients/register.
     */
    public Patient register(
            String name,
            String email,
            String phone,
            String password,
            String insurancePlanCode
    ) throws ServiceException {
        Map<String, Object> payload = new HashMap<>();
        payload.put("name", name);
        payload.put("email", email);
        payload.put("phone", phone);
        payload.put("password", password);
        if (insurancePlanCode != null && !insurancePlanCode.isBlank()) {
            payload.put("insurance_plan_code", insurancePlanCode.trim());
        }

        String url = ServiceConfig.getPatientServiceUrl() + "/api/patients/register";
        return RestClientSupport.post(url, payload, Patient.class);
    }

    /**
     * Authenticates a patient via POST /api/patients/login.
     */
    public Patient login(String email, String password) throws ServiceException {
        Map<String, Object> payload = new HashMap<>();
        payload.put("email", email);
        payload.put("password", password);

        String url = ServiceConfig.getPatientServiceUrl() + "/api/patients/login";
        return RestClientSupport.post(url, payload, Patient.class);
    }

    /**
     * Fetches a single patient's profile via GET /api/patients/{patient_id}.
     */
    public Patient getPatient(int patientId) throws ServiceException {
        String url = ServiceConfig.getPatientServiceUrl() + "/api/patients/" + patientId;
        return RestClientSupport.get(url, Patient.class);
    }
}
