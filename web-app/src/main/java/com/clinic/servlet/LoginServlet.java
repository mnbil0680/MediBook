package com.clinic.servlet;

import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;

@WebServlet("/login")
public class LoginServlet extends HttpServlet {

    @Override
    protected void doPost(
            HttpServletRequest request,
            HttpServletResponse response
    ) throws IOException {

        String email = request.getParameter("email");
        String password = request.getParameter("password");

        // Later: Call PatientClient to communicate
        // with the Flask authentication API.

        System.out.println("Login request received: " + email);

        response.sendRedirect("index.jsp");
    }
}