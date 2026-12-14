package com.clinic.servlet;

import com.clinic.client.AppointmentClient;
import com.clinic.client.ServiceException;
import com.clinic.model.Appointment;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;

/**
 * Confirms a booking through Appointment Service POST /api/appointments/book
 * and renders confirmation.jsp with the appointment number and total.
 */
@WebServlet("/book")
public class BookServlet extends HttpServlet {

    private final AppointmentClient appointmentClient = new AppointmentClient();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        String doctorId = request.getParameter("doctorId");
        String slotId = request.getParameter("slotId");
        StringBuilder target = new StringBuilder(request.getContextPath())
                .append("/quote?doctorId=").append(doctorId == null ? "" : doctorId)
                .append("&slotId=").append(slotId == null ? "" : slotId);
        response.sendRedirect(target.toString());
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        Integer patientId = ServletSupport.requirePatientId(request, response);
        if (patientId == null) {
            return;
        }
        ServletSupport.setCommonAttributes(request);

        Integer doctorId = ServletSupport.parsePositiveInt(request.getParameter("doctorId"));
        Integer slotId = ServletSupport.parsePositiveInt(request.getParameter("slotId"));
        String reason = ServletSupport.trimOrNull(request.getParameter("reason"));

        if (doctorId == null || slotId == null) {
            ServletSupport.forwardToError(
                    request,
                    response,
                    400,
                    "VALIDATION_ERROR",
                    "The selected doctor or slot is invalid."
            );
            return;
        }
        if (reason == null) {
            request.setAttribute(
                    "errorMessage",
                    "Please tell the clinic why you are booking (the reason is required)."
            );
            try {
                BookingSupport.prepareQuote(
                        request, response, patientId, doctorId, slotId, null
                );
            } catch (ServiceException ex) {
                ServletSupport.forwardWithError(request, response, "/book.jsp", ex);
            }
            return;
        }

        try {
            Appointment appointment = appointmentClient.book(
                    patientId, doctorId, slotId, reason
            );
            request.setAttribute("appointment", appointment);
            request.setAttribute("activeNav", "slots");
            request.getRequestDispatcher("/confirmation.jsp").forward(request, response);
        } catch (ServiceException ex) {
            ServletSupport.forwardWithError(request, response, "/book.jsp", ex);
        }
    }
}
