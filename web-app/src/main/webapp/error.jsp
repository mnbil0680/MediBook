<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="com.clinic.client.ServiceConfig" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%
    if (request.getAttribute("clinicName") == null) {
        request.setAttribute("clinicName", ServiceConfig.getClinicName());
    }

    Integer status = (Integer) request.getAttribute("statusCode");
    if (status == null) {
        status = (Integer) request.getAttribute("jakarta.servlet.error.status_code");
    }
    if (status == null) {
        status = 500;
    }

    String message = (String) request.getAttribute("errorMessage");
    if (message == null || message.isBlank()) {
        message = (String) request.getAttribute("jakarta.servlet.error.message");
    }
    if (message == null || message.isBlank()) {
        message = status == 404
                ? "We could not find the page or record you asked for."
                : "A service could not complete the request. Please try again.";
    }

    String code = (String) request.getAttribute("errorCode");
    if (code == null || code.isBlank()) {
        code = "HTTP_" + status;
    }

    String title;
    switch (status) {
        case 400: title = "That request needs a little fixing."; break;
        case 401: title = "Please sign in again."; break;
        case 403: title = "That page is not yours."; break;
        case 404: title = "We could not find that page."; break;
        case 409: title = "That action is no longer possible."; break;
        case 503: title = "A clinic service is taking a short break."; break;
        default: title = status >= 500
                ? "Something went wrong on our side."
                : "That request could not be completed.";
    }

    request.setAttribute("statusCode", status);
    request.setAttribute("errorCode", code);
    request.setAttribute("errorMessage", message);
    request.setAttribute("errorTitle", title);
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="theme-color" content="#0E1A5C">
    <meta name="description" content="MediBook error page.">
    <title>Error <c:out value="${statusCode}" /> — <c:out value="${clinicName}" /></title>
    <link rel="icon" href="assets/favicon.svg" type="image/svg+xml">
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&amp;display=swap" rel="stylesheet">
    <link rel="stylesheet" href="css/style.css">
    <script src="js/app.js" defer></script>
</head>
<body>

<%@ include file="/WEB-INF/fragments/navbar.jspf" %>

<main>
    <section class="error-page">
        <div class="container">
            <div class="error-card">
                <div class="error-card__code" aria-hidden="true"><c:out value="${statusCode}" /></div>
                <span class="badge badge--muted"><c:out value="${errorCode}" /></span>
                <h1><c:out value="${errorTitle}" /></h1>
                <p class="error-card__message"><c:out value="${errorMessage}" /></p>
                <p class="error-card__hint">
                    The JSP pages never call Flask directly; the Servlet received this message from the
                    service and passed it here without exposing a stack trace.
                </p>
                <div class="error-card__actions">
                    <c:choose>
                        <c:when test="${not empty sessionScope.patient_id}">
                            <a class="btn btn-primary" href="doctors">Back to doctors</a>
                            <a class="btn btn-outline" href="my-appointments">My appointments</a>
                        </c:when>
                        <c:otherwise>
                            <a class="btn btn-primary" href="login.jsp">Sign in</a>
                            <a class="btn btn-outline" href="register.jsp">Create account</a>
                        </c:otherwise>
                    </c:choose>
                </div>
            </div>
        </div>
    </section>
</main>

<footer class="site-footer site-footer--compact">
    <div class="container">
        <div class="footer-bottom">
            <span>&copy; <span data-year>2026</span> <c:out value="${clinicName}" /> Clinic. All rights reserved.</span>
            <span><a href="doctors">Doctors</a> &middot; <a href="slots">Available slots</a></span>
        </div>
    </div>
</footer>

</body>
</html>
