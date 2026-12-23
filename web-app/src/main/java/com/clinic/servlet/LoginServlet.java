package com.clinic.servlet;

import com.clinic.client.PatientClient;
import com.clinic.client.ServiceException;
import com.clinic.model.Patient;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;

/**
 * Authenticates patients against Patient Service POST /api/patients/login
 * and stores the logged-in patient_id in HttpSession.
 */
@WebServlet("/login")
public class LoginServlet extends HttpServlet {

    private final PatientClient patientClient = new PatientClient();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        ServletSupport.setCommonAttributes(request);
        request.getRequestDispatcher("/login.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        String email = ServletSupport.trimOrNull(request.getParameter("email"));
        String password = request.getParameter("password");

        request.setAttribute("formEmail", email);

        if (email == null || password == null || password.isEmpty()) {
            ServletSupport.forwardWithValidationError(
                    request,
                    response,
                    "/login.jsp",
                    "Email and password are required."
            );
            return;
        }

        try {
            Patient patient = patientClient.login(email, password);
            HttpSession session = request.getSession(true);
            session.setAttribute("patient_id", patient.getPatientId());
            session.setAttribute("patient_name", patient.getName());
            response.sendRedirect(request.getContextPath() + "/doctors");
        } catch (ServiceException ex) {
            if (ex.getStatusCode() == 401
                    || ex.getStatusCode() == 400
                    || "INVALID_CREDENTIALS".equals(ex.getErrorCode())) {
                ServletSupport.forwardWithValidationError(
                        request,
                        response,
                        "/login.jsp",
                        "Invalid email or password. Please check your details and try again."
                );
                return;
            }
            ServletSupport.forwardWithError(request, response, "/login.jsp", ex);
        }
    }
}
