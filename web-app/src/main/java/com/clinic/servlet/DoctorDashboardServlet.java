package com.clinic.servlet;

import com.clinic.client.AppointmentClient;
import com.clinic.client.DoctorClient;
import com.clinic.client.PatientClient;
import com.clinic.client.ServiceException;
import com.clinic.model.Appointment;
import com.clinic.model.AppointmentRow;
import com.clinic.model.Doctor;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

/**
 * F1 doctor dashboard: a day view of appointments for one doctor, with a
 * Mark completed action that grows the patient's loyalty counter.
 */
@WebServlet("/doctor-dashboard")
public class DoctorDashboardServlet extends HttpServlet {

    private final DoctorClient doctorClient = new DoctorClient();
    private final AppointmentClient appointmentClient = new AppointmentClient();
    private final PatientClient patientClient = new PatientClient();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        if (ServletSupport.requirePatientId(request, response) == null) {
            return;
        }
        ServletSupport.setCommonAttributes(request);

        String date = ServletSupport.trimOrNull(request.getParameter("date"));

        try {
            List<Doctor> doctors = doctorClient.getDoctors(null);
            Integer doctorId = ServletSupport.parsePositiveInt(
                    request.getParameter("doctorId")
            );
            if (doctorId == null && !doctors.isEmpty()) {
                doctorId = doctors.get(0).getDoctorId();
            }

            List<AppointmentRow> rows = new ArrayList<>();
            Doctor selectedDoctor = null;
            if (doctorId != null) {
                selectedDoctor = doctorClient.getDoctor(doctorId);
                List<Appointment> appointments =
                        appointmentClient.listForDoctor(doctorId, date);
                for (Appointment appointment : appointments) {
                    rows.add(new AppointmentRow(
                            appointment,
                            selectedDoctor,
                            doctorClient.getSlot(appointment.getSlotId()),
                            patientClient.getPatient(appointment.getPatientId()),
                            null
                    ));
                }
            }

            request.setAttribute("doctors", doctors);
            request.setAttribute("selectedDoctor", selectedDoctor);
            request.setAttribute("selectedDate", date == null ? "" : date);
            request.setAttribute("appointments", rows);
            request.setAttribute("activeNav", "doctor");
            request.setAttribute("notice", request.getParameter("completed") == null
                    ? null
                    : "Visit completed. The patient's loyalty counter was updated.");
            request.getRequestDispatcher("/doctor.jsp").forward(request, response);
        } catch (ServiceException ex) {
            if (request.getAttribute("doctors") == null) {
                request.setAttribute("doctors", Collections.emptyList());
            }
            request.setAttribute("appointments", Collections.emptyList());
            ServletSupport.forwardWithError(request, response, "/doctor.jsp", ex);
        }
    }
}
