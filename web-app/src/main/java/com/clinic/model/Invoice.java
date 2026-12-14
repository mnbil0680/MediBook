package com.clinic.model;

import com.google.gson.annotations.SerializedName;

/**
 * DTO for a Billing Service invoice. Money fields are JSON numbers.
 */
public class Invoice {

    @SerializedName("invoice_id")
    private int invoiceId;

    @SerializedName("appointment_id")
    private int appointmentId;

    @SerializedName("patient_id")
    private int patientId;

    @SerializedName("consultation_fee")
    private double consultationFee;

    @SerializedName("loyalty_discount")
    private double loyaltyDiscount;

    @SerializedName("insurance_covered")
    private double insuranceCovered;

    @SerializedName("booking_fee")
    private double bookingFee;

    private double total;
    private String status;

    public int getInvoiceId() {
        return invoiceId;
    }

    public int getAppointmentId() {
        return appointmentId;
    }

    public int getPatientId() {
        return patientId;
    }

    public double getConsultationFee() {
        return consultationFee;
    }

    public double getLoyaltyDiscount() {
        return loyaltyDiscount;
    }

    public double getInsuranceCovered() {
        return insuranceCovered;
    }

    public double getBookingFee() {
        return bookingFee;
    }

    public double getTotal() {
        return total;
    }

    public String getStatus() {
        return status;
    }
}
