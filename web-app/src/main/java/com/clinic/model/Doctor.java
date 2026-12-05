package com.clinic.model;

import com.google.gson.annotations.SerializedName;

/**
 * DTO matching a Doctor JSON object from the Doctor & Schedule Service (:5002).
 */
public class Doctor {

    @SerializedName("doctor_id")
    private int doctorId;

    private String name;
    private String specialty;

    @SerializedName("consultation_fee")
    private double consultationFee;

    private String room;

    public Doctor() {
    }

    public int getDoctorId() {
        return doctorId;
    }

    public void setDoctorId(int doctorId) {
        this.doctorId = doctorId;
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name;
    }

    public String getSpecialty() {
        return specialty;
    }

    public void setSpecialty(String specialty) {
        this.specialty = specialty;
    }

    public double getConsultationFee() {
        return consultationFee;
    }

    public void setConsultationFee(double consultationFee) {
        this.consultationFee = consultationFee;
    }

    public String getRoom() {
        return room;
    }

    public void setRoom(String room) {
        this.room = room;
    }

    /**
     * Builds two-letter initials (ignoring a leading "Dr." title) for avatar badges in JSP views.
     */
    public String getInitials() {
        if (name == null || name.isBlank()) {
            return "DR";
        }
        String cleaned = name.trim().replaceFirst("(?i)^dr\\.?\\s+", "");
        String[] parts = cleaned.split("\\s+");
        if (parts.length >= 2) {
            return ("" + parts[0].charAt(0) + parts[1].charAt(0)).toUpperCase();
        }
        return cleaned.substring(0, Math.min(2, cleaned.length())).toUpperCase();
    }
}
