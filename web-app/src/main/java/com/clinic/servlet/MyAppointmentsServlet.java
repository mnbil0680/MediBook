package com.clinic.servlet;

import com.clinic.client.BillingClient;
import com.clinic.client.DoctorClient;
import com.clinic.client.PatientClient;
import com.clinic.client.ServiceException;
import com.clinic.model.Appointment;
import com.clinic.model.AppointmentRow;
import com.clinic.model.Invoice;
import com.clinic.model.Patient;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.util.ArrayList;
import java.util.List;

/**
 * Patient visit history: appointments through the Patient Service proxy,
 * enriched with doctor, slot and invoice data for my-appointments.jsp.
 */
@WebServlet("/my-appointments")
public class MyAppointmentsServlet extends HttpServlet {

    private final DoctorClient doctorClient = new DoctorClient();
    private final PatientClient patientClient = new PatientClient();
    private final BillingClient billingClient = new BillingClient();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        Integer patientId = ServletSupport.requirePatientId(request, response);
        if (patientId == null) {
            return;
        }
        ServletSupport.setCommonAttributes(request);

        try {
            Patient patient = patientClient.getPatient(patientId);
            List<Appointment> appointments = patientClient.getAppointments(patientId);
            List<AppointmentRow> rows = new ArrayList<>();

            for (Appointment appointment : appointments) {
                Invoice invoice = null;
                try {
                    invoice = billingClient.getInvoiceForAppointment(
                            appointment.getAppointmentId()
                    );
                } catch (ServiceException ex) {
                    if (ex.getStatusCode() != 404) {
                        throw ex;
                    }
                }
                rows.add(new AppointmentRow(
                        appointment,
                        doctorClient.getDoctor(appointment.getDoctorId()),
                        doctorClient.getSlot(appointment.getSlotId()),
                        patient,
                        invoice
                ));
            }

            request.setAttribute("patient", patient);
            request.setAttribute("appointments", rows);
            request.setAttribute("activeNav", "visits");
            if (request.getParameter("rescheduled") != null) {
                request.setAttribute(
                        "notice",
                        "Appointment rescheduled. The new time is shown below."
                );
            } else if (request.getParameter("cancelled") != null) {
                request.setAttribute(
                        "notice",
                        "Appointment cancelled. The slot is available again."
                );
            } else {
                request.setAttribute("notice", null);
            }
            request.getRequestDispatcher("/my-appointments.jsp").forward(request, response);
        } catch (ServiceException ex) {
            ServletSupport.forwardWithError(request, response, "/my-appointments.jsp", ex);
        }
    }
}
