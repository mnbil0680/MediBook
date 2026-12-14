package com.clinic.servlet;

import com.clinic.client.AppointmentClient;
import com.clinic.client.DoctorClient;
import com.clinic.client.ServiceException;
import com.clinic.model.Appointment;
import com.clinic.model.Doctor;
import com.clinic.model.Slot;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * F2 bonus: moves a CONFIRMED appointment to another available slot for the
 * same doctor. The invoice stays unchanged; the Appointment Service notifies
 * the patient with type RESCHEDULED.
 */
@WebServlet("/reschedule")
public class RescheduleServlet extends HttpServlet {

    private final AppointmentClient appointmentClient = new AppointmentClient();
    private final DoctorClient doctorClient = new DoctorClient();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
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
                    "Choose an appointment to reschedule."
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
            if (!appointment.isConfirmed()) {
                ServletSupport.forwardToError(
                        request,
                        response,
                        409,
                        "INVALID_STATUS",
                        "Only confirmed appointments can be rescheduled."
                );
                return;
            }

            Doctor doctor = doctorClient.getDoctor(appointment.getDoctorId());
            Map<String, List<Slot>> slotsByDate = new LinkedHashMap<>();
            for (Slot slot : doctorClient.getDoctorSlots(appointment.getDoctorId(), null)) {
                if (!"AVAILABLE".equals(slot.getStatus())
                        || slot.getSlotId() == appointment.getSlotId()) {
                    continue;
                }
                slotsByDate
                        .computeIfAbsent(slot.getSlotDate(), k -> new ArrayList<>())
                        .add(slot);
            }

            request.setAttribute("appointment", appointment);
            request.setAttribute("doctor", doctor);
            request.setAttribute("slotsByDate", slotsByDate);
            request.setAttribute("activeNav", "visits");
            request.getRequestDispatcher("/reschedule.jsp").forward(request, response);
        } catch (ServiceException ex) {
            ServletSupport.forwardWithError(request, response, "/reschedule.jsp", ex);
        }
    }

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
        Integer newSlotId = ServletSupport.parsePositiveInt(
                request.getParameter("newSlotId")
        );
        if (appointmentId == null || newSlotId == null) {
            ServletSupport.forwardToError(
                    request,
                    response,
                    400,
                    "VALIDATION_ERROR",
                    "Choose a new time for the appointment."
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
            appointmentClient.reschedule(appointmentId, newSlotId);
            response.sendRedirect(
                    request.getContextPath()
                            + "/my-appointments?rescheduled=" + appointmentId
            );
        } catch (ServiceException ex) {
            ServletSupport.forwardWithError(request, response, "/reschedule.jsp", ex);
        }
    }
}
