package com.clinic.model;

import com.google.gson.annotations.SerializedName;

/**
 * DTO matching Patient JSON payloads from the Patient Service (:5004).
 */
public class Patient {

    @SerializedName("patient_id")
    private int patientId;

    private String name;
    private String email;
    private String phone;

    @SerializedName("insurance_plan_code")
    private String insurancePlanCode;

    @SerializedName("completed_visits")
    private int completedVisits;

    public Patient() {
    }

    public int getPatientId() {
        return patientId;
    }

    public void setPatientId(int patientId) {
        this.patientId = patientId;
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name;
    }

    public String getEmail() {
        return email;
    }

    public void setEmail(String email) {
        this.email = email;
    }

    public String getPhone() {
        return phone;
    }

    public void setPhone(String phone) {
        this.phone = phone;
    }

    public String getInsurancePlanCode() {
        return insurancePlanCode;
    }

    public void setInsurancePlanCode(String insurancePlanCode) {
        this.insurancePlanCode = insurancePlanCode;
    }

    public int getCompletedVisits() {
        return completedVisits;
    }

    public void setCompletedVisits(int completedVisits) {
        this.completedVisits = completedVisits;
    }

    /**
     * Two-letter initials for the patient avatar in dashboard views.
     */
    public String getInitials() {
        if (name == null || name.isBlank()) {
            return "PT";
        }
        String[] parts = name.trim().split("\\s+");
        if (parts.length >= 2) {
            return ("" + parts[0].charAt(0) + parts[1].charAt(0)).toUpperCase();
        }
        return parts[0].substring(0, Math.min(2, parts[0].length())).toUpperCase();
    }
}
