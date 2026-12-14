package com.clinic.model;

import com.google.gson.annotations.SerializedName;

/**
 * DTO for an Appointment Service response, including the joined slot date/time
 * and the nested doctor, slot and invoice payloads returned by booking.
 */
public class Appointment {

    @SerializedName("appointment_id")
    private int appointmentId;

    @SerializedName("patient_id")
    private int patientId;

    @SerializedName("doctor_id")
    private int doctorId;

    @SerializedName("slot_id")
    private int slotId;

    private String reason;
    private String status;

    @SerializedName("slot_date")
    private String slotDate;

    @SerializedName("start_time")
    private String startTime;

    @SerializedName("created_at")
    private String createdAt;

    @SerializedName("updated_at")
    private String updatedAt;

    private Doctor doctor;
    private Slot slot;
    private Invoice invoice;
    private String notification;

    @SerializedName("completed_visits")
    private int completedVisits;

    public int getAppointmentId() {
        return appointmentId;
    }

    public int getPatientId() {
        return patientId;
    }

    public int getDoctorId() {
        return doctorId;
    }

    public int getSlotId() {
        return slotId;
    }

    public String getReason() {
        return reason;
    }

    public String getStatus() {
        return status;
    }

    public String getSlotDate() {
        return slotDate;
    }

    public String getStartTime() {
        return startTime;
    }

    public String getCreatedAt() {
        return createdAt;
    }

    public String getUpdatedAt() {
        return updatedAt;
    }

    public Doctor getDoctor() {
        return doctor;
    }

    public Slot getSlot() {
        return slot;
    }

    public Invoice getInvoice() {
        return invoice;
    }

    public String getNotification() {
        return notification;
    }

    public int getCompletedVisits() {
        return completedVisits;
    }

    public boolean isConfirmed() {
        return "CONFIRMED".equals(status);
    }

    public boolean isCompleted() {
        return "COMPLETED".equals(status);
    }

    public boolean isCancelled() {
        return "CANCELLED".equals(status);
    }
}
