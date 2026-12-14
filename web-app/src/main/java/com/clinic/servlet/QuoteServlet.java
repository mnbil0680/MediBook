package com.clinic.servlet;

import com.clinic.client.ServiceException;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;

/**
 * Shows the price breakdown before a booking is confirmed by calling
 * Billing Service POST /api/billing/quote.
 */
@WebServlet("/quote")
public class QuoteServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        Integer patientId = ServletSupport.requirePatientId(request, response);
        if (patientId == null) {
            return;
        }
        ServletSupport.setCommonAttributes(request);

        Integer doctorId = ServletSupport.parsePositiveInt(request.getParameter("doctorId"));
        Integer slotId = ServletSupport.parsePositiveInt(request.getParameter("slotId"));
        if (doctorId == null || slotId == null) {
            ServletSupport.forwardToError(
                    request,
                    response,
                    400,
                    "VALIDATION_ERROR",
                    "Choose a doctor and a slot before requesting a quote."
            );
            return;
        }

        try {
            BookingSupport.prepareQuote(
                    request,
                    response,
                    patientId,
                    doctorId,
                    slotId,
                    null
            );
        } catch (ServiceException ex) {
            ServletSupport.forwardWithError(request, response, "/book.jsp", ex);
        }
    }
}
