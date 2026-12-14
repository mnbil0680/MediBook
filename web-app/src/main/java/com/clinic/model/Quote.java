package com.clinic.model;

import com.google.gson.annotations.SerializedName;

/**
 * DTO for the Billing Service quote response. All money fields are JSON numbers.
 */
public class Quote {

    @SerializedName("consultation_fee")
    private double consultationFee;

    @SerializedName("loyalty_discount")
    private double loyaltyDiscount;

    @SerializedName("insurance_covered")
    private double insuranceCovered;

    @SerializedName("booking_fee")
    private double bookingFee;

    private double total;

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
}
