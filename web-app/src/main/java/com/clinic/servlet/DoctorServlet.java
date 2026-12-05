package com.clinic.servlet;

import com.clinic.client.DoctorClient;
import com.clinic.client.ServiceException;
import com.clinic.model.Doctor;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.util.Collections;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;

/**
 * Loads doctors (with optional specialty filtering) from Doctor & Schedule Service
 * and renders them on index.jsp.
 */
@WebServlet("/doctors")
public class DoctorServlet extends HttpServlet {

    private final DoctorClient doctorClient = new DoctorClient();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        if (ServletSupport.requirePatientId(request, response) == null) {
            return;
        }
        ServletSupport.setCommonAttributes(request);

        String specialty = ServletSupport.trimOrNull(request.getParameter("specialty"));

        try {
            List<Doctor> allDoctors = doctorClient.getDoctors(null);
            Set<String> specialties = new LinkedHashSet<>();
            for (Doctor doc : allDoctors) {
                if (doc.getSpecialty() != null && !doc.getSpecialty().isBlank()) {
                    specialties.add(doc.getSpecialty());
                }
            }

            List<Doctor> doctors = (specialty != null)
                    ? doctorClient.getDoctors(specialty)
                    : allDoctors;

            request.setAttribute("doctors", doctors);
            request.setAttribute("specialties", specialties);
            request.setAttribute("selectedSpecialty", specialty != null ? specialty : "");
            request.getRequestDispatcher("/index.jsp").forward(request, response);
        } catch (ServiceException ex) {
            request.setAttribute("doctors", Collections.emptyList());
            request.setAttribute("specialties", Collections.emptySet());
            request.setAttribute("selectedSpecialty", specialty != null ? specialty : "");
            ServletSupport.forwardWithError(request, response, "/index.jsp", ex);
        }
    }
}
