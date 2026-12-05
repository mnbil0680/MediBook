package com.clinic.servlet;

import com.clinic.client.DoctorClient;
import com.clinic.client.ServiceException;
import com.clinic.model.Doctor;
import com.clinic.model.Slot;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Loads doctors and available appointment slots grouped by date for slots.jsp.
 */
@WebServlet("/slots")
public class SlotServlet extends HttpServlet {

    private final DoctorClient doctorClient = new DoctorClient();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        if (ServletSupport.requirePatientId(request, response) == null) {
            return;
        }
        ServletSupport.setCommonAttributes(request);

        String rawDoctorId = ServletSupport.trimOrNull(request.getParameter("doctorId"));
        String dateFilter = ServletSupport.trimOrNull(request.getParameter("date"));
        String specialtyFilter = ServletSupport.trimOrNull(request.getParameter("specialty"));

        try {
            List<Doctor> doctors = doctorClient.getDoctors(specialtyFilter);
            Set<String> specialties = new LinkedHashSet<>();
            for (Doctor d : doctorClient.getDoctors(null)) {
                if (d.getSpecialty() != null && !d.getSpecialty().isBlank()) {
                    specialties.add(d.getSpecialty());
                }
            }

            request.setAttribute("doctors", doctors);
            request.setAttribute("specialties", specialties);
            request.setAttribute("selectedSpecialty", specialtyFilter != null ? specialtyFilter : "");
            request.setAttribute("selectedDate", dateFilter != null ? dateFilter : "");

            Doctor selectedDoctor = null;
            if (rawDoctorId != null) {
                Integer doctorId = ServletSupport.parsePositiveInt(rawDoctorId);
                if (doctorId == null) {
                    request.setAttribute("slotsByDate", Collections.emptyMap());
                    ServletSupport.forwardWithValidationError(
                            request,
                            response,
                            "/slots.jsp",
                            "Invalid doctor ID."
                    );
                    return;
                }
                selectedDoctor = doctorClient.getDoctor(doctorId);
            } else if (!doctors.isEmpty()) {
                selectedDoctor = doctors.get(0);
            }

            Map<String, List<Slot>> slotsByDate = new LinkedHashMap<>();
            if (selectedDoctor != null) {
                List<Slot> slots = doctorClient.getDoctorSlots(selectedDoctor.getDoctorId(), dateFilter);
                for (Slot slot : slots) {
                    slotsByDate
                            .computeIfAbsent(slot.getSlotDate(), k -> new ArrayList<>())
                            .add(slot);
                }
            }

            request.setAttribute("selectedDoctor", selectedDoctor);
            request.setAttribute("slotsByDate", slotsByDate);
            request.getRequestDispatcher("/slots.jsp").forward(request, response);
        } catch (ServiceException ex) {
            if (request.getAttribute("doctors") == null) {
                request.setAttribute("doctors", Collections.emptyList());
            }
            if (request.getAttribute("specialties") == null) {
                request.setAttribute("specialties", Collections.emptySet());
            }
            request.setAttribute("slotsByDate", Collections.emptyMap());
            request.setAttribute("selectedSpecialty", specialtyFilter != null ? specialtyFilter : "");
            request.setAttribute("selectedDate", dateFilter != null ? dateFilter : "");
            ServletSupport.forwardWithError(request, response, "/slots.jsp", ex);
        }
    }
}
