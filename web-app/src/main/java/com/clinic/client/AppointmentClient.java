package com.clinic.client;

import com.clinic.model.Appointment;
import com.google.gson.reflect.TypeToken;

import java.lang.reflect.Type;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * REST client for the Appointment Service (:5001): booking, history, cancel,
 * completion and reschedule.
 */
public class AppointmentClient {

    private static final Type APPOINTMENT_LIST_TYPE =
            new TypeToken<List<Appointment>>() {}.getType();

    public Appointment book(int patientId, int doctorId, int slotId, String reason)
            throws ServiceException {
        Map<String, Object> payload = new HashMap<>();
        payload.put("patient_id", patientId);
        payload.put("doctor_id", doctorId);
        payload.put("slot_id", slotId);
        payload.put("reason", reason);

        String url = ServiceConfig.getAppointmentServiceUrl() + "/api/appointments/book";
        return RestClientSupport.post(url, payload, Appointment.class);
    }

    public Appointment get(int appointmentId) throws ServiceException {
        String url = ServiceConfig.getAppointmentServiceUrl()
                + "/api/appointments/" + appointmentId;
        return RestClientSupport.get(url, Appointment.class);
    }

    public List<Appointment> listForPatient(int patientId) throws ServiceException {
        String url = ServiceConfig.getAppointmentServiceUrl()
                + "/api/appointments?patient_id=" + patientId;
        return RestClientSupport.get(url, APPOINTMENT_LIST_TYPE);
    }

    public List<Appointment> listForDoctor(int doctorId, String date) throws ServiceException {
        StringBuilder url = new StringBuilder(ServiceConfig.getAppointmentServiceUrl())
                .append("/api/appointments?doctor_id=")
                .append(doctorId);
        if (date != null && !date.isBlank()) {
            url.append("&date=").append(RestClientSupport.encode(date.trim()));
        }
        return RestClientSupport.get(url.toString(), APPOINTMENT_LIST_TYPE);
    }

    public Appointment cancel(int appointmentId) throws ServiceException {
        String url = ServiceConfig.getAppointmentServiceUrl()
                + "/api/appointments/" + appointmentId + "/cancel";
        return RestClientSupport.put(url, null, Appointment.class);
    }

    public Appointment complete(int appointmentId) throws ServiceException {
        String url = ServiceConfig.getAppointmentServiceUrl()
                + "/api/appointments/" + appointmentId + "/complete";
        return RestClientSupport.put(url, null, Appointment.class);
    }

    public Appointment reschedule(int appointmentId, int newSlotId) throws ServiceException {
        Map<String, Object> payload = new HashMap<>();
        payload.put("slot_id", newSlotId);
        String url = ServiceConfig.getAppointmentServiceUrl()
                + "/api/appointments/" + appointmentId + "/reschedule";
        return RestClientSupport.put(url, payload, Appointment.class);
    }
}
