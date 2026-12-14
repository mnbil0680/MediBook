package com.clinic.servlet;

import com.clinic.client.ServiceConfig;
import com.clinic.client.ServiceException;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;

/**
 * Shared helper utilities for Phase 1 Servlets: session guard, parameter parsing,
 * and forwarding errors back to the active Phase 1 JSP with a friendly alert message.
 */
final class ServletSupport {

    private ServletSupport() {
    }

    /**
     * Checks that a logged-in patient exists in {@link HttpSession}.
     * Redirects to {@code login.jsp} and returns {@code null} when unauthenticated.
     */
    static Integer requirePatientId(HttpServletRequest request, HttpServletResponse response)
            throws IOException {
        HttpSession session = request.getSession(false);
        if (session == null || session.getAttribute("patient_id") == null) {
            response.sendRedirect(request.getContextPath() + "/login.jsp");
            return null;
        }
        Object attr = session.getAttribute("patient_id");
        if (attr instanceof Integer id) {
            return id;
        }
        try {
            return Integer.parseInt(String.valueOf(attr));
        } catch (NumberFormatException ex) {
            session.invalidate();
            response.sendRedirect(request.getContextPath() + "/login.jsp");
            return null;
        }
    }

    /**
     * Populates common UI attributes (clinic name and logged-in patient name) on the request.
     */
    static void setCommonAttributes(HttpServletRequest request) {
        request.setAttribute("clinicName", ServiceConfig.getClinicName());
        HttpSession session = request.getSession(false);
        if (session != null) {
            request.setAttribute("sessionPatientId", session.getAttribute("patient_id"));
            request.setAttribute("sessionPatientName", session.getAttribute("patient_name"));
        }
    }

    /**
     * Parses a positive integer parameter, returning {@code null} if missing or non-positive.
     */
    static Integer parsePositiveInt(String raw) {
        if (raw == null || raw.isBlank()) {
            return null;
        }
        try {
            int value = Integer.parseInt(raw.trim());
            return value > 0 ? value : null;
        } catch (NumberFormatException ex) {
            return null;
        }
    }

    static String trimOrNull(String raw) {
        if (raw == null) {
            return null;
        }
        String trimmed = raw.trim();
        return trimmed.isEmpty() ? null : trimmed;
    }

    /**
     * Sends a backend {@link ServiceException} to error.jsp with the service's
     * status, code and friendly message. No stack trace ever reaches the page.
     */
    static void forwardWithError(
            HttpServletRequest request,
            HttpServletResponse response,
            String jspPath,
            ServiceException ex
    ) throws ServletException, IOException {
        forwardToError(request, response, ex);
    }

    static void forwardToError(
            HttpServletRequest request,
            HttpServletResponse response,
            ServiceException ex
    ) throws ServletException, IOException {
        setCommonAttributes(request);
        int status = ex.getStatusCode();
        if (status < 400 || status > 599) {
            status = 502;
        }
        response.setStatus(status);
        request.setAttribute("statusCode", status);
        request.setAttribute("errorCode", ex.getErrorCode());
        request.setAttribute("errorMessage", ex.getMessage());
        request.getRequestDispatcher("/error.jsp").forward(request, response);
    }

    static void forwardToError(
            HttpServletRequest request,
            HttpServletResponse response,
            int status,
            String code,
            String message
    ) throws ServletException, IOException {
        forwardToError(
                request,
                response,
                new ServiceException(status, code, message)
        );
    }

    /**
     * Forwards a client-input validation error back to the active JSP.
     */
    static void forwardWithValidationError(
            HttpServletRequest request,
            HttpServletResponse response,
            String jspPath,
            String message
    ) throws ServletException, IOException {
        setCommonAttributes(request);
        request.setAttribute("statusCode", 400);
        request.setAttribute("errorCode", "VALIDATION_ERROR");
        request.setAttribute("errorMessage", message);
        request.getRequestDispatcher(jspPath).forward(request, response);
    }
}
