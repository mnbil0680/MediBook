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
 * Cancels a CONFIRMED appointment for the signed-in patient. The Appointment
 * Service releases the slot and cancels the invoice.
 */
@WebServlet("/cancel")
public class CancelServlet extends HttpServlet {

    private final AppointmentClient appointmentClient = new AppointmentClient();

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        Integer patientId = ServletSupport.requirePatientId(request, response);
        if (patientId == null) {
            return;
        }
        ServletSupport.setCommonAttributes(request);

        Integer appointmentId = ServletSupport.parsePositiveInt(
                request.getParameter("appointmentId")
        );
        if (appointmentId == null) {
            ServletSupport.forwardToError(
                    request,
                    response,
                    400,
                    "VALIDATION_ERROR",
                    "Choose an appointment to cancel."
            );
            return;
        }

        try {
            Appointment appointment = appointmentClient.get(appointmentId);
            if (appointment.getPatientId() != patientId) {
                ServletSupport.forwardToError(
                        request,
                        response,
                        403,
                        "FORBIDDEN",
                        "That appointment belongs to another patient."
                );
                return;
            }
            appointmentClient.cancel(appointmentId);
            response.sendRedirect(
                    request.getContextPath() + "/my-appointments?cancelled=" + appointmentId
            );
        } catch (ServiceException ex) {
            ServletSupport.forwardWithError(request, response, "/my-appointments.jsp", ex);
        }
    }
}
