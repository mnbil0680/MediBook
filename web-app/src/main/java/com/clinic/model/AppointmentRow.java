package com.clinic.model;

/**
 * A single row on the patient history or doctor dashboard pages: an appointment
 * plus the doctor, slot, patient and invoice data needed to render it.
 */
public class AppointmentRow {

    private final Appointment appointment;
    private final Doctor doctor;
    private final Slot slot;
    private final Patient patient;
    private final Invoice invoice;

    public AppointmentRow(
            Appointment appointment,
            Doctor doctor,
            Slot slot,
            Patient patient,
            Invoice invoice
    ) {
        this.appointment = appointment;
        this.doctor = doctor;
        this.slot = slot;
        this.patient = patient;
        this.invoice = invoice;
    }

    public Appointment getAppointment() {
        return appointment;
    }

    public Doctor getDoctor() {
        return doctor;
    }

    public Slot getSlot() {
        return slot;
    }

    public Patient getPatient() {
        return patient;
    }

    public Invoice getInvoice() {
        return invoice;
    }

    public String getSlotDate() {
        if (slot != null && slot.getSlotDate() != null) {
            return slot.getSlotDate();
        }
        return appointment != null ? appointment.getSlotDate() : null;
    }

    public String getStartTime() {
        if (slot != null && slot.getStartTime() != null) {
            return slot.getStartTime();
        }
        return appointment != null ? appointment.getStartTime() : null;
    }

    public String getRoom() {
        return doctor != null ? doctor.getRoom() : null;
    }
}
