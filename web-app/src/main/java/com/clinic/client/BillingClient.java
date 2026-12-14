package com.clinic.client;

import com.clinic.model.Invoice;
import com.clinic.model.Quote;

import java.util.HashMap;
import java.util.Map;

/**
 * REST client for the Billing Service (:5003): price quotes and invoices.
 */
public class BillingClient {

    /**
     * Prices a booking before it is confirmed (POST /api/billing/quote).
     */
    public Quote quote(int patientId, int doctorId) throws ServiceException {
        Map<String, Object> payload = new HashMap<>();
        payload.put("patient_id", patientId);
        payload.put("doctor_id", doctorId);

        String url = ServiceConfig.getBillingServiceUrl() + "/api/billing/quote";
        return RestClientSupport.post(url, payload, Quote.class);
    }

    /**
     * Reads the invoice for an appointment using the path named in section 5
     * (GET /api/billing/invoices/{appointment_id}).
     */
    public Invoice getInvoiceForAppointment(int appointmentId) throws ServiceException {
        String url = ServiceConfig.getBillingServiceUrl()
                + "/api/billing/invoices/" + appointmentId;
        return RestClientSupport.get(url, Invoice.class);
    }

    /**
     * Cancels the invoice attached to an appointment.
     */
    public Invoice cancelInvoiceForAppointment(int appointmentId) throws ServiceException {
        String url = ServiceConfig.getBillingServiceUrl()
                + "/api/billing/invoices/" + appointmentId + "/cancel";
        return RestClientSupport.put(url, null, Invoice.class);
    }
}
