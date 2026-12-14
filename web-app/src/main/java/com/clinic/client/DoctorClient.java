package com.clinic.client;

import com.clinic.model.Doctor;
import com.clinic.model.Slot;
import com.google.gson.reflect.TypeToken;

import java.lang.reflect.Type;
import java.util.List;

/**
 * REST client for Phase 1 Doctor & Schedule Service (:5002) operations:
 * listing doctors, filtering by specialty, getting a doctor, and listing available slots.
 */
public class DoctorClient {

    private static final Type DOCTOR_LIST_TYPE = new TypeToken<List<Doctor>>() {}.getType();
    private static final Type SLOT_LIST_TYPE = new TypeToken<List<Slot>>() {}.getType();

    /**
     * Lists all doctors, optionally filtered by specialty (GET /api/doctors?specialty=...).
     */
    public List<Doctor> getDoctors(String specialty) throws ServiceException {
        StringBuilder url = new StringBuilder(ServiceConfig.getDoctorServiceUrl())
                .append("/api/doctors");
        if (specialty != null && !specialty.isBlank()) {
            url.append("?specialty=").append(RestClientSupport.encode(specialty.trim()));
        }
        return RestClientSupport.get(url.toString(), DOCTOR_LIST_TYPE);
    }

    /**
     * Fetches a single doctor by ID (GET /api/doctors/{doctor_id}).
     */
    public Doctor getDoctor(int doctorId) throws ServiceException {
        String url = ServiceConfig.getDoctorServiceUrl() + "/api/doctors/" + doctorId;
        return RestClientSupport.get(url, Doctor.class);
    }

    /**
     * Lists available slots for a doctor, optionally filtered by date YYYY-MM-DD
     * (GET /api/doctors/{doctor_id}/slots?date=...).
     */
    public List<Slot> getDoctorSlots(int doctorId, String date) throws ServiceException {
        StringBuilder url = new StringBuilder(ServiceConfig.getDoctorServiceUrl())
                .append("/api/doctors/")
                .append(doctorId)
                .append("/slots");
        if (date != null && !date.isBlank()) {
            url.append("?date=").append(RestClientSupport.encode(date.trim()));
        }
        return RestClientSupport.get(url.toString(), SLOT_LIST_TYPE);
    }

    /**
     * Fetches a single slot by ID (GET /api/slots/{slot_id}).
     */
    public Slot getSlot(int slotId) throws ServiceException {
        String url = ServiceConfig.getDoctorServiceUrl() + "/api/slots/" + slotId;
        return RestClientSupport.get(url, Slot.class);
    }
}
