package com.clinic.servlet;

import com.clinic.client.BillingClient;
import com.clinic.client.DoctorClient;
import com.clinic.client.ServiceException;
import com.clinic.model.Doctor;
import com.clinic.model.Quote;
import com.clinic.model.Slot;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;

/**
 * Shared quote preparation for QuoteServlet and BookServlet. The JSP never
 * calls Flask: this class performs the Billing quote and loads the doctor/slot.
 */
final class BookingSupport {

    private BookingSupport() {
    }

    static void prepareQuote(
            HttpServletRequest request,
            HttpServletResponse response,
            int patientId,
            int doctorId,
            int slotId,
            String reason
    ) throws ServletException, IOException, ServiceException {
        DoctorClient doctorClient = new DoctorClient();
        BillingClient billingClient = new BillingClient();

        Doctor doctor = doctorClient.getDoctor(doctorId);
        Slot slot = doctorClient.getSlot(slotId);

        if (slot.getDoctorId() != doctorId) {
            ServletSupport.forwardToError(
                    request,
                    response,
                    400,
                    "INVALID_SLOT",
                    "The selected slot does not belong to this doctor."
            );
            return;
        }
        if (!"AVAILABLE".equals(slot.getStatus())) {
            ServletSupport.forwardToError(
                    request,
                    response,
                    409,
                    "SLOT_NOT_AVAILABLE",
                    "That slot is no longer available. Please choose another time."
            );
            return;
        }

        Quote quote = billingClient.quote(patientId, doctorId);

        request.setAttribute("doctor", doctor);
        request.setAttribute("slot", slot);
        request.setAttribute("quote", quote);
        request.setAttribute("reason", reason == null ? "" : reason);
        request.setAttribute("activeNav", "slots");
        request.getRequestDispatcher("/book.jsp").forward(request, response);
    }
}
