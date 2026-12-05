package com.clinic.servlet;

import com.clinic.client.PatientClient;
import com.clinic.client.ServiceException;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;

/**
 * Handles patient registration by forwarding form input to Patient Service POST /api/patients/register.
 */
@WebServlet("/register")
public class RegisterServlet extends HttpServlet {

    private final PatientClient patientClient = new PatientClient();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        ServletSupport.setCommonAttributes(request);
        request.getRequestDispatcher("/register.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        String name = ServletSupport.trimOrNull(request.getParameter("name"));
        String email = ServletSupport.trimOrNull(request.getParameter("email"));
        String phone = ServletSupport.trimOrNull(request.getParameter("phone"));
        String password = request.getParameter("password");

        String planCode = ServletSupport.trimOrNull(request.getParameter("insurancePlanCode"));
        if (planCode == null) {
            planCode = ServletSupport.trimOrNull(request.getParameter("insurance_plan_code"));
        }

        request.setAttribute("formName", name);
        request.setAttribute("formEmail", email);
        request.setAttribute("formPhone", phone);
        request.setAttribute("formPlanCode", planCode);

        if (name == null || email == null || phone == null || password == null || password.isEmpty()) {
            ServletSupport.forwardWithValidationError(
                    request,
                    response,
                    "/register.jsp",
                    "Please fill in all required registration fields."
            );
            return;
        }

        try {
            patientClient.register(name, email, phone, password, planCode);
            response.sendRedirect(request.getContextPath() + "/login.jsp?registered=1");
        } catch (ServiceException ex) {
            ServletSupport.forwardWithError(request, response, "/register.jsp", ex);
        }
    }
}
