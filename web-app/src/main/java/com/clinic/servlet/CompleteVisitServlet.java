package com.clinic.servlet;

import com.clinic.client.AppointmentClient;
import com.clinic.client.ServiceException;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;

/**
 * Marks a CONFIRMED appointment COMPLETED. The Appointment Service increments
 * the patient's completed_visits and sends the COMPLETED notification.
 */
@WebServlet("/doctor/complete")
public class CompleteVisitServlet extends HttpServlet {

    private final AppointmentClient appointmentClient = new AppointmentClient();

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        if (ServletSupport.requirePatientId(request, response) == null) {
            return;
        }
        ServletSupport.setCommonAttributes(request);

        Integer appointmentId = ServletSupport.parsePositiveInt(
                request.getParameter("appointmentId")
        );
        String doctorId = request.getParameter("doctorId");
        String date = request.getParameter("date");

        if (appointmentId == null) {
            ServletSupport.forwardToError(
                    request,
                    response,
                    400,
                    "VALIDATION_ERROR",
                    "Choose an appointment to complete."
            );
            return;
        }

        try {
            appointmentClient.complete(appointmentId);
            StringBuilder target = new StringBuilder(request.getContextPath())
                    .append("/doctor-dashboard?completed=").append(appointmentId);
            if (doctorId != null && !doctorId.isBlank()) {
                target.append("&doctorId=").append(doctorId);
            }
            if (date != null && !date.isBlank()) {
                target.append("&date=").append(date);
            }
            response.sendRedirect(target.toString());
        } catch (ServiceException ex) {
            ServletSupport.forwardWithError(request, response, "/doctor.jsp", ex);
        }
    }
}
